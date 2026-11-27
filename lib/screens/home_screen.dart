import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../data/store.dart';
import '../l10n/strings.dart';
import '../models/models.dart';
import '../services/backup.dart';
import '../services/export.dart';
import '../services/text_tools.dart';
import '../widgets/category_sheet.dart';
import '../widgets/import_dialog.dart';
import '../widgets/ios.dart';
import '../widgets/month_calendar.dart';
import 'freewrite_screen.dart';
import 'joke_editor_screen.dart';
import 'settings_screen.dart';
import 'shows_screen.dart';

/// The whole app starts here: search, tag filter, the list, and two buttons
/// at the bottom (freewrite and new joke). Everything else is under "...".
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _search = TextEditingController();
  String? _tagFilter; // null = all
  String? _categoryFilter; // null = all

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _open(Widget screen) => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => screen));

  Future<void> _export() async {
    try {
      await shareExport(store);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(L.t('exportFailed'))));
    }
  }

  void _say(String message) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));

  /// Picks an exported file, reads all of it, and only then asks what to do.
  Future<void> _import() async {
    try {
      final file = await FilePicker.pickFile(
          type: FileType.custom, allowedExtensions: ['txt']);
      if (file == null) return;
      final backup = parseBackup(utf8.decode(await file.readAsBytes()));
      if (!mounted) return;
      final mode = await askImportMode(context, backup, store.jokes.length);
      if (mode == null) return;
      if (mode == ImportMode.merge) {
        final result = await store.mergeBackup(backup);
        if (!mounted) return;
        _say(L.t('merged', {'a': '${result.added}', 'b': '${result.skipped}'}));
      } else {
        await store.replaceWithBackup(backup);
        if (!mounted) return;
        _say(L.t('replaced', {'a': '${backup.jokes.length}'}));
      }
    } on FormatException {
      if (mounted) _say(L.t('importBadFile'));
    } catch (_) {
      if (mounted) _say(L.t('importFailed'));
    }
  }

  bool _matches(Joke j, String? tag, String? categoryId) {
    if (tag != null && !j.tagIds.contains(tag)) return false;
    if (categoryId != null && j.categoryId != categoryId) return false;
    final q = foldForSearch(_search.text.trim());
    if (q.isEmpty) return true;
    if (foldForSearch(j.text).contains(q)) return true;
    final category =
        j.categoryId == null ? null : store.categoryById(j.categoryId!);
    if (category != null &&
        foldForSearch(store.categoryLabel(category)).contains(q)) {
      return true;
    }
    return j.tagIds
        .any((id) => foldForSearch(store.tagById(id)?.name ?? '').contains(q));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final scheme = Theme.of(context).colorScheme;
        final usedTags = store.tags
            .where((t) => store.jokes.any((j) => j.tagIds.contains(t.id)))
            .toList();
        // A filtered tag can disappear (merged, or its last joke deleted).
        final tag = usedTags.any((t) => t.id == _tagFilter) ? _tagFilter : null;
        final usedCategories = store.categories
            .where((c) => store.jokes.any((j) => j.categoryId == c.id))
            .toList();
        final category =
            usedCategories.where((c) => c.id == _categoryFilter).firstOrNull;
        final list = store.jokes
            .where((j) => _matches(j, tag, category?.id))
            .toList()
          ..sort((a, b) => b.updated.compareTo(a.updated));

        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: CustomScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverToBoxAdapter(child: _header()),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                    child: CupertinoSearchTextField(
                      controller: _search,
                      placeholder: L.t('search'),
                      style: TextStyle(color: scheme.onSurface),
                      backgroundColor: scheme.surfaceContainerHighest,
                      onChanged: (_) => setState(() {}),
                      onSuffixTap: () => setState(_search.clear),
                    ),
                  ),
                ),
                if (usedTags.isNotEmpty || usedCategories.isNotEmpty)
                  SliverToBoxAdapter(
                      child:
                          _filterRow(usedCategories, category, usedTags, tag)),
                if (list.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Text(
                        L.t(store.jokes.isEmpty ? 'empty' : 'noResults'),
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.only(top: 4, bottom: 16),
                    sliver: SliverList.builder(
                      itemCount: list.length,
                      itemBuilder: (_, i) =>
                          _row(list[i], i == 0, i == list.length - 1),
                    ),
                  ),
              ],
            ),
          ),
          bottomNavigationBar: _bottomBar(),
        );
      },
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 8, 4),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Image.asset(
                Theme.of(context).brightness == Brightness.dark
                    ? 'assets/images/header_dark.png'
                    : 'assets/images/header.png',
                height: 44,
                filterQuality: FilterQuality.medium,
                semanticLabel: 'notes4jokes',
              ),
            ),
          ),
          PopupMenuButton<VoidCallback>(
            tooltip: L.t('more'),
            icon: Icon(CupertinoIcons.ellipsis_circle,
                color: Theme.of(context).colorScheme.primary),
            position: PopupMenuPosition.under,
            onSelected: (action) => action(),
            itemBuilder: (_) => [
              _menuItem(CupertinoIcons.calendar, 'calendar',
                  () => _open(const ShowsScreen())),
              _menuItem(CupertinoIcons.share, 'export', _export),
              _menuItem(CupertinoIcons.arrow_down_doc, 'import', _import),
              _menuItem(CupertinoIcons.gear, 'settings',
                  () => _open(const SettingsScreen())),
            ],
          ),
        ],
      ),
    );
  }

  PopupMenuItem<VoidCallback> _menuItem(
      IconData icon, String key, VoidCallback action) {
    return PopupMenuItem(
      value: action,
      child: Row(
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 12),
          Text(L.t(key)),
        ],
      ),
    );
  }

  /// One line: a single category button, then the tags.
  Widget _filterRow(List<JokeCategory> categories, JokeCategory? category,
      List<Tag> tags, String? selected) {
    final scheme = Theme.of(context).colorScheme;
    Widget chip(String label, String? id) => Padding(
          padding: const EdgeInsetsDirectional.only(end: 8),
          child: ChoiceChip(
            label: Text(label),
            selected: selected == id,
            onSelected: (_) => setState(() => _tagFilter = id),
          ),
        );
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 8, 0),
      child: Row(
        children: [
          if (categories.isNotEmpty)
            TextButton.icon(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 4),
              ),
              icon: Icon(
                  category == null
                      ? CupertinoIcons.folder
                      : CupertinoIcons.folder_fill,
                  size: 18),
              label: Text(
                  '${category == null ? L.t('categories') : store.categoryLabel(category)} \u25BE'),
              onPressed: () async {
                final id = await showCategorySheet(context,
                    categories: categories,
                    selected: category?.id,
                    noneLabel: L.t('allCats'));
                if (id == null || !mounted) return;
                setState(() => _categoryFilter = id.isEmpty ? null : id);
              },
            ),
          if (categories.isNotEmpty && tags.isNotEmpty)
            SizedBox(
                height: 24,
                child: VerticalDivider(width: 20, color: scheme.outline)),
          if (tags.isNotEmpty) chip(L.t('allCategories'), null),
          for (final t in tags) chip(tagLabel(t.name), t.id),
        ],
      ),
    );
  }

  /// One row of the grouped list; first and last rows round the card corners.
  Widget _row(Joke j, bool first, bool last) {
    final scheme = Theme.of(context).colorScheme;
    final lines = j.text.trim().split('\n');
    final title = lines.first;
    final rest = lines.skip(1).join(' ').trim();
    final tags = j.tagIds
        .map((id) => store.tagById(id)?.name)
        .whereType<String>()
        .map(tagLabel)
        .join(' ');
    final small = TextStyle(fontSize: 14, color: scheme.onSurfaceVariant);
    final category =
        j.categoryId == null ? null : store.categoryById(j.categoryId!);
    const radius = Radius.circular(12);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Material(
        color: scheme.surfaceContainer,
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.vertical(
          top: first ? radius : Radius.zero,
          bottom: last ? radius : Radius.zero,
        ),
        child: InkWell(
          onTap: () => _open(JokeEditorScreen(joke: j)),
          onLongPress: () async {
            if (await confirmDelete(context, L.t('deleteJokeQ'))) {
              store.deleteJoke(j.id);
            }
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        textDirection: directionOf(title),
                        maxLines: rest.isEmpty ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w600)),
                    if (rest.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(rest,
                            textDirection: directionOf(rest),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: small),
                      ),
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text.rich(
                        TextSpan(children: [
                          if (category != null)
                            TextSpan(
                              text: '${store.categoryLabel(category)}   ',
                              style: TextStyle(
                                  color: scheme.primary,
                                  fontWeight: FontWeight.w600),
                            ),
                          TextSpan(
                              text: [
                            _date(j.updated),
                            if (tags.isNotEmpty) tags
                          ].join('   ')),
                        ]),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: small.copyWith(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
              if (!last) const Divider(indent: 16),
            ],
          ),
        ),
      ),
    );
  }

  String _date(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    final now = DateTime.now();
    if (d.year == now.year && d.month == now.month && d.day == now.day) {
      return '${two(d.hour)}:${two(d.minute)}';
    }
    if (d.year != now.year) return formatDate(d);
    return L.isRtl ? '${d.day}/${d.month}' : '${d.day}.${d.month}.';
  }

  Widget _bottomBar() {
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  backgroundColor: scheme.surfaceContainer,
                  foregroundColor: scheme.primary,
                ),
                icon: const Icon(CupertinoIcons.scribble),
                // One line even with a large system font.
                label: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(L.t('freewrite'),
                      maxLines: 1, style: const TextStyle(fontSize: 17)),
                ),
                onPressed: () => _open(const FreewriteScreen()),
              ),
            ),
            const SizedBox(width: 12),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(64, 52)),
              onPressed: () => _open(const JokeEditorScreen()),
              child: Icon(CupertinoIcons.square_pencil,
                  semanticLabel: L.t('newJoke')),
            ),
          ],
        ),
      ),
    );
  }
}
