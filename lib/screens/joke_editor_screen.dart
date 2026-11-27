import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../data/store.dart';
import '../l10n/strings.dart';
import '../models/models.dart';
import '../services/phone_calendar.dart';
import '../services/pomodoro.dart';
import '../services/text_tools.dart';
import '../theme.dart';
import '../widgets/category_sheet.dart';
import '../widgets/ios.dart';
import '../widgets/keyword_controller.dart';
import '../widgets/month_calendar.dart';
import '../widgets/tag_sheet.dart';
import 'follow_along_screen.dart';
import 'freewrite_screen.dart';
import 'joke_details_screen.dart';

enum _Action { followAlong, toCalendar, delete }

/// A plain page to write on, with the joke's tags along the bottom. Saves by
/// itself. Select a word to mark it as a keyword from the selection menu.
class JokeEditorScreen extends StatefulWidget {
  final Joke? joke;
  const JokeEditorScreen({super.key, this.joke});

  @override
  State<JokeEditorScreen> createState() => _JokeEditorScreenState();
}

class _JokeEditorScreenState extends State<JokeEditorScreen>
    with WidgetsBindingObserver {
  late final Joke _joke;
  late final KeywordController _text;
  late String _saved;
  Timer? _debounce;
  bool _deleted = false;

  @override
  void initState() {
    super.initState();
    final j = widget.joke;
    // Work on a copy so the stored joke only changes through upsertJoke.
    _joke = j == null
        ? Joke(id: AppStore.newId())
        : Joke.fromJson(
            jsonDecode(jsonEncode(j.toJson())) as Map<String, dynamic>);
    _text = KeywordController(text: _joke.text)..ranges = [..._joke.keywords];
    _saved = _snapshot();
    _text.addListener(_scheduleSave);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _save();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _debounce?.cancel();
    _text.dispose();
    super.dispose();
  }

  /// Everything but the timestamp, to tell whether anything really changed.
  String _snapshot() {
    _joke.text = _text.text;
    _joke.keywords = _text.ranges;
    return jsonEncode(_joke.toJson()..remove('updated'));
  }

  void _scheduleSave() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), _save);
  }

  void _save() {
    _debounce?.cancel();
    if (_deleted) return;
    final now = _snapshot();
    if (now == _saved || _joke.text.trim().isEmpty) return;
    _saved = now;
    store.upsertJoke(_joke);
  }

  void _tagsChanged() {
    setState(() {});
    _scheduleSave();
  }

  Future<void> _pickCategory() async {
    final id = await showCategorySheet(context,
        categories: store.categories,
        selected: _joke.categoryId,
        noneLabel: L.t('noCategory'));
    if (id == null || !mounted) return;
    setState(() => _joke.categoryId = id.isEmpty ? null : id);
    _scheduleSave();
  }

  /// Saves the joke, asks for the day, then hands it to the phone's calendar.
  Future<void> _addToCalendar() async {
    if (_text.text.trim().isEmpty) return;
    _save();
    FocusScope.of(context).unfocus();
    final day = await showModalBottomSheet<DateTime>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: MonthCalendar(
            selected: DateTime.now(),
            onSelected: (d) => Navigator.pop(ctx, d),
          ),
        ),
      ),
    );
    if (day == null || !mounted) return;
    var failed = false;
    try {
      final added = await addToPhoneCalendar(_text.text, day);
      // On iOS false only means the window was closed without saving.
      failed = !added && !Platform.isIOS;
    } catch (_) {
      failed = true;
    }
    if (!failed || !mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(L.t('calendarFailed'))));
  }

  Future<void> _push(Widget screen) async {
    _save();
    FocusScope.of(context).unfocus();
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  Future<void> _onAction(_Action action) async {
    switch (action) {
      case _Action.followAlong:
        await _push(Theme(
            data: AppTheme.dark,
            child:
                FollowAlongScreen(joke: Joke(id: _joke.id, text: _text.text))));
      case _Action.toCalendar:
        await _addToCalendar();
      case _Action.delete:
        if (!await confirmDelete(context, L.t('deleteJokeQ'))) return;
        if (!mounted) return;
        _deleted = true;
        store.deleteJoke(_joke.id);
        Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _save();
      },
      child: Scaffold(
        backgroundColor: scheme.surfaceContainer,
        appBar: AppBar(
          backgroundColor: scheme.surfaceContainer,
          actions: [
            IconButton(
              icon: const Icon(CupertinoIcons.scribble),
              tooltip: L.t('freewrite'),
              onPressed: () => _push(const FreewriteScreen()),
            ),
            IconButton(
              icon: const Icon(CupertinoIcons.info_circle),
              tooltip: L.t('details'),
              onPressed: () => _push(
                  JokeDetailsScreen(joke: _joke, onChanged: _scheduleSave)),
            ),
            PopupMenuButton<_Action>(
              tooltip: L.t('more'),
              icon: const Icon(CupertinoIcons.ellipsis_circle),
              position: PopupMenuPosition.under,
              onSelected: _onAction,
              itemBuilder: (_) => [
                PopupMenuItem(
                    value: _Action.followAlong,
                    child: Text(L.t('followAlong'))),
                PopupMenuItem(
                    value: _Action.toCalendar, child: Text(L.t('toCalendar'))),
                PopupMenuItem(
                    value: _Action.delete,
                    child: Text(L.t('delete'),
                        style: const TextStyle(
                            color: CupertinoColors.destructiveRed))),
              ],
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(child: _page(scheme)),
              _tagBar(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _page(ColorScheme scheme) {
    return AutoDirection(
      controller: _text,
      builder: (direction) => TextField(
        textDirection: direction,
        controller: _text,
        onTap: pomodoro.dismiss,
        onChanged: (_) => pomodoro.dismiss(),
        autofocus: widget.joke == null,
        expands: true,
        maxLines: null,
        textAlignVertical: TextAlignVertical.top,
        textCapitalization: TextCapitalization.sentences,
        style: const TextStyle(fontSize: 18, height: 1.5, letterSpacing: 0),
        decoration: InputDecoration(
          hintText: L.t('hint'),
          hintStyle: TextStyle(color: scheme.onSurfaceVariant),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        ),
        contextMenuBuilder: (context, editable) {
          final sel = _text.selection;
          final marked = sel.isValid &&
              _text.ranges.any((r) => sel.start <= r.end && sel.end >= r.start);
          ContextMenuButtonItem item(String key, VoidCallback action) =>
              ContextMenuButtonItem(
                label: L.t(key),
                onPressed: () {
                  action();
                  editable.hideToolbar();
                },
              );
          return AdaptiveTextSelectionToolbar.buttonItems(
            anchors: editable.contextMenuAnchors,
            buttonItems: [
              if (sel.isValid && !sel.isCollapsed) ...[
                item('mark', _text.markSelection),
                item('toCategory', () {
                  _text.markSelection();
                  _pickCategory();
                }),
              ],
              if (marked) item('unmark', _text.unmarkSelection),
              ...editable.contextMenuButtonItems,
            ],
          );
        },
      ),
    );
  }

  /// Category on the left (one, broad), tags after it (many, with #).
  Widget _tagBar() {
    final names = _joke.tagIds
        .map((id) => store.tagById(id)?.name)
        .whereType<String>()
        .toList();
    void open() => showTagSheet(context, _joke.tagIds, _tagsChanged);
    final category =
        _joke.categoryId == null ? null : store.categoryById(_joke.categoryId!);
    return Column(
      children: [
        const Divider(),
        SizedBox(
          width: double.infinity,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                TextButton.icon(
                  icon: Icon(
                      category == null
                          ? CupertinoIcons.folder
                          : CupertinoIcons.folder_fill,
                      size: 18),
                  label: Text(category == null
                      ? L.t('category')
                      : store.categoryLabel(category)),
                  onPressed: _pickCategory,
                ),
                const SizedBox(height: 24, child: VerticalDivider(width: 20)),
                for (final n in names)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child:
                        ActionChip(label: Text(tagLabel(n)), onPressed: open),
                  ),
                TextButton.icon(
                  icon: const Icon(CupertinoIcons.tag, size: 18),
                  label: Text(L.t(names.isEmpty ? 'addTag' : 'tags')),
                  onPressed: open,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
