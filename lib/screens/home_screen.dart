import 'package:flutter/material.dart';

import '../data/store.dart';
import '../l10n/strings.dart';
import '../models/models.dart';
import 'joke_editor_screen.dart';
import 'pomodoro_screen.dart';
import 'show_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  String _query = '';
  String? _categoryFilter; // null = all categories

  Future<void> _addCategory() async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(L.t('newCategory')),
        content: TextField(controller: ctrl, autofocus: true),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: Text(L.t('no'))),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
              child: Text(L.t('save'))),
        ],
      ),
    );
    if (name != null && name.isNotEmpty) {
      final c = store.createCategory(name);
      setState(() => _categoryFilter = c.id);
    }
  }

  Future<void> _mergeSimilarTags() async {
    var found = false;
    // Re-scan after each merge, since merging changes the pairs.
    while (mounted) {
      final pairs = store.similarPairs();
      if (pairs.isEmpty) break;
      found = true;
      final a = pairs.first[0];
      final b = pairs.first[1];
      final merge = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          content: Text(L.t('mergeQ', {'a': a.name, 'b': b.name})),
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
      if (merge == true) {
        store.mergeTags(a, b);
      } else {
        break; // don't nag: stop at the first "no"
      }
    }
    if (!found && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(L.t('noSimilar'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: _tab == 0
              ? TextField(
                  decoration: InputDecoration(
                    hintText: L.t('search'),
                    prefixIcon: const Icon(Icons.search),
                    border: InputBorder.none,
                  ),
                  onChanged: (v) => setState(() => _query = v.trim()),
                )
              : Text(L.t('shows')),
          actions: [
            IconButton(
              icon: const Icon(Icons.timer_outlined),
              tooltip: L.t('pomodoro'),
              onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PomodoroScreen())),
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              onSelected: (v) {
                if (v == 'merge') {
                  _mergeSimilarTags();
                } else {
                  store.setLang(v);
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                    value: 'merge', child: Text(L.t('mergeTags'))),
                const PopupMenuDivider(),
                for (final e in L.languages.entries)
                  CheckedPopupMenuItem(
                    value: e.key,
                    checked: store.lang == e.key,
                    child: Text(e.value),
                  ),
              ],
            ),
          ],
        ),
        body: _tab == 0 ? _jokesList() : _showsList(),
        floatingActionButton: FloatingActionButton(
          onPressed: () {
            if (_tab == 0) {
              Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const JokeEditorScreen()));
            } else {
              final show =
                  Show(id: AppStore.newId(), name: L.t('newShow'));
              store.upsertShow(show);
              Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => ShowScreen(showId: show.id)));
            }
          },
          child: const Icon(Icons.add),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: [
            NavigationDestination(
                icon: const Icon(Icons.edit_note), label: L.t('jokes')),
            NavigationDestination(
                icon: const Icon(Icons.theater_comedy), label: L.t('shows')),
          ],
        ),
      ),
    );
  }

  bool _matches(Joke j) {
    if (_categoryFilter != null && j.categoryId != _categoryFilter) {
      return false;
    }
    if (_query.isEmpty) return true;
    final q = _query.toLowerCase();
    if (j.text.toLowerCase().contains(q)) return true;
    return j.tagIds.any(
        (id) => (store.tagById(id)?.name.toLowerCase() ?? '').contains(q));
  }

  Widget _categoryFilterRow() {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: ChoiceChip(
              label: Text(L.t('allCategories')),
              selected: _categoryFilter == null,
              onSelected: (_) => setState(() => _categoryFilter = null),
            ),
          ),
          for (final c in store.categories)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: GestureDetector(
                onLongPress: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      content: Text(L.t('deleteCategoryQ', {'a': c.name})),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: Text(L.t('no'))),
                        FilledButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: Text(L.t('delete'))),
                      ],
                    ),
                  );
                  if (ok == true) {
                    if (_categoryFilter == c.id) {
                      setState(() => _categoryFilter = null);
                    }
                    store.deleteCategory(c.id);
                  }
                },
                child: ChoiceChip(
                  label: Text(c.name),
                  selected: _categoryFilter == c.id,
                  onSelected: (_) => setState(() => _categoryFilter = c.id),
                ),
              ),
            ),
          ActionChip(
            avatar: const Icon(Icons.add, size: 18),
            label: Text(L.t('newCategory')),
            onPressed: _addCategory,
          ),
        ],
      ),
    );
  }

  Widget _jokesList() {
    final list = store.jokes.where(_matches).toList();
    return Column(
      children: [
        _categoryFilterRow(),
        Expanded(
          child: list.isEmpty
              ? Center(child: Text(L.t('empty')))
              : ListView.separated(
                  padding: const EdgeInsets.only(bottom: 88),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final j = list[i];
                    final tagNames = j.tagIds
                        .map((id) => store.tagById(id)?.name)
                        .whereType<String>()
                        .join(' · ');
                    final categoryName =
                        j.categoryId == null ? null : store.categoryById(j.categoryId!)?.name;
                    return ListTile(
                      title: Text(j.text,
                          maxLines: 2, overflow: TextOverflow.ellipsis),
                      subtitle: Row(
                        children: [
                          for (var s = 1; s <= 5; s++)
                            Icon(s <= j.rating ? Icons.star : Icons.star_border,
                                size: 14, color: Colors.amber),
                          const SizedBox(width: 8),
                          Text(L.t(j.status.name)),
                          if (categoryName != null) ...[
                            const SizedBox(width: 8),
                            Icon(Icons.folder_outlined,
                                size: 14,
                                color: Theme.of(context).colorScheme.primary),
                            Text(categoryName),
                          ],
                          if (tagNames.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            Flexible(
                                child: Text(tagNames,
                                    overflow: TextOverflow.ellipsis)),
                          ],
                        ],
                      ),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => JokeEditorScreen(joke: j))),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _showsList() {
    if (store.shows.isEmpty) return Center(child: Text(L.t('noShows')));
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 88),
      itemCount: store.shows.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final s = store.shows[i];
        final total = store.jokesOfShow(s).fold<int>(
            0, (sum, j) => sum + j.estSeconds);
        final minutes = (total / 60).round();
        return ListTile(
          title: Text(s.name),
          subtitle: Text(L.t('ofMin',
              {'a': '$minutes', 'b': '${s.targetMinutes}'})),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => ShowScreen(showId: s.id))),
        );
      },
    );
  }
}
