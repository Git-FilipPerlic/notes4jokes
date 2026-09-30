import 'package:flutter/material.dart';

import '../data/store.dart';
import '../l10n/strings.dart';
import '../models/models.dart';
import '../widgets/keyword_controller.dart';
import '../widgets/lined_paper.dart';
import '../widgets/recordings_panel.dart';
import 'follow_along_screen.dart';

class JokeEditorScreen extends StatefulWidget {
  final Joke? joke;
  const JokeEditorScreen({super.key, this.joke});

  @override
  State<JokeEditorScreen> createState() => _JokeEditorScreenState();
}

class _JokeEditorScreenState extends State<JokeEditorScreen> {
  late final Joke _joke;
  late final KeywordController _text;
  final _tagField = TextEditingController();

  @override
  void initState() {
    super.initState();
    final j = widget.joke;
    _joke = j == null
        ? Joke(id: AppStore.newId())
        : Joke(
            id: j.id,
            text: j.text,
            keywords: [...j.keywords],
            tagIds: {...j.tagIds},
            categoryId: j.categoryId,
            rating: j.rating,
            status: j.status,
            recordings: [...j.recordings],
          );
    _text = KeywordController(text: _joke.text)..ranges = [..._joke.keywords];
  }

  @override
  void dispose() {
    _text.dispose();
    _tagField.dispose();
    super.dispose();
  }

  void _saveAndClose() {
    _joke.text = _text.text;
    _joke.keywords = _text.ranges;
    if (_joke.text.trim().isNotEmpty) store.upsertJoke(_joke);
    Navigator.of(context).pop();
  }

  Future<void> _addTag() async {
    final name = _tagField.text.trim();
    if (name.isEmpty) return;
    _tagField.clear();

    final similar = store.similarTo(name);
    if (similar != null) {
      final merge = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          content: Text(L.t('mergeQ', {'a': name, 'b': similar.name})),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(L.t('no'))),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(L.t('yes'))),
          ],
        ),
      );
      if (!mounted) return;
      if (merge == true) {
        setState(() => _joke.tagIds.add(similar.id));
        return;
      }
    }
    final tag = store.createTag(name);
    setState(() => _joke.tagIds.add(tag.id));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _saveAndClose();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.joke == null ? L.t('newJoke') : L.t('jokes')),
          actions: [
            IconButton(
              icon: const Icon(Icons.visibility_outlined),
              tooltip: L.t('followAlong'),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => FollowAlongScreen(
                      joke: Joke(id: _joke.id, text: _text.text)))),
            ),
            if (widget.joke != null)
              IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: L.t('delete'),
                onPressed: () {
                  store.deleteJoke(_joke.id);
                  Navigator.of(context).pop();
                },
              ),
            TextButton(onPressed: _saveAndClose, child: Text(L.t('save'))),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            LinedPaper(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(48, 10, 16, 10),
                child: TextField(
                  controller: _text,
                  autofocus: widget.joke == null,
                  minLines: 6,
                  maxLines: null,
                  cursorColor: const Color(0xFF7A1631),
                  style: const TextStyle(
                    fontSize: 18,
                    height: 1.4,
                    color: Colors.black87,
                  ),
                  decoration: InputDecoration(
                    hintText: L.t('hint'),
                    hintStyle: const TextStyle(color: Colors.black45),
                    border: InputBorder.none,
                    isCollapsed: true,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                FilledButton.tonalIcon(
                  icon: const Icon(Icons.highlight),
                  label: Text(L.t('mark')),
                  onPressed: () => setState(_text.markSelection),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.highlight_off),
                  tooltip: L.t('unmark'),
                  onPressed: () => setState(_text.unmarkSelection),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(L.t('markHelp'),
                  style: Theme.of(context).textTheme.bodySmall),
            ),
            const Divider(height: 32),
            Text(L.t('rating'), style: Theme.of(context).textTheme.titleSmall),
            Row(
              children: [
                for (var i = 1; i <= 5; i++)
                  IconButton(
                    icon: Icon(
                      i <= _joke.rating ? Icons.star : Icons.star_border,
                      color: Colors.amber,
                    ),
                    onPressed: () => setState(
                        () => _joke.rating = _joke.rating == i ? 0 : i),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(L.t('status'), style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            SegmentedButton<JokeStatus>(
              segments: [
                ButtonSegment(
                    value: JokeStatus.rough, label: Text(L.t('rough'))),
                ButtonSegment(
                    value: JokeStatus.tested, label: Text(L.t('tested'))),
                ButtonSegment(
                    value: JokeStatus.ready, label: Text(L.t('ready'))),
              ],
              selected: {_joke.status},
              onSelectionChanged: (s) => setState(() => _joke.status = s.first),
            ),
            const Divider(height: 32),
            Text(L.t('category'), style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            ListenableBuilder(
              listenable: store,
              builder: (context, _) => Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final c in store.categories)
                    ChoiceChip(
                      label: Text(c.name),
                      selected: _joke.categoryId == c.id,
                      onSelected: (on) => setState(
                          () => _joke.categoryId = on ? c.id : null),
                    ),
                  ActionChip(
                    avatar: const Icon(Icons.add, size: 18),
                    label: Text(L.t('newCategory')),
                    onPressed: () async {
                      final ctrl = TextEditingController();
                      final name = await showDialog<String>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: Text(L.t('newCategory')),
                          content: TextField(controller: ctrl, autofocus: true),
                          actions: [
                            TextButton(
                                onPressed: () => Navigator.pop(ctx),
                                child: Text(L.t('no'))),
                            FilledButton(
                                onPressed: () =>
                                    Navigator.pop(ctx, ctrl.text.trim()),
                                child: Text(L.t('save'))),
                          ],
                        ),
                      );
                      if (name != null && name.isNotEmpty) {
                        final c = store.createCategory(name);
                        setState(() => _joke.categoryId = c.id);
                      }
                    },
                  ),
                ],
              ),
            ),
            const Divider(height: 32),
            Text(L.t('tags'), style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            ListenableBuilder(
              listenable: store,
              builder: (context, _) => Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final t in store.tags)
                    FilterChip(
                      label: Text(t.name),
                      selected: _joke.tagIds.contains(t.id),
                      onSelected: (on) => setState(() {
                        on ? _joke.tagIds.add(t.id) : _joke.tagIds.remove(t.id);
                      }),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _tagField,
                    decoration: InputDecoration(
                      hintText: L.t('addTag'),
                      isDense: true,
                      border: const OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _addTag(),
                  ),
                ),
                IconButton(icon: const Icon(Icons.add), onPressed: _addTag),
              ],
            ),
            const Divider(height: 32),
            Text(L.t('recordings'),
                style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            RecordingsPanel(
              recordings: _joke.recordings,
              onChanged: (list) => setState(() => _joke.recordings = list),
            ),
          ],
        ),
      ),
    );
  }
}
