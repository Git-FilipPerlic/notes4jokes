import 'package:flutter/material.dart';

import '../data/store.dart';
import '../l10n/strings.dart';
import '../models/models.dart';
import 'stage_screen.dart';

class ShowScreen extends StatefulWidget {
  final String showId;
  const ShowScreen({super.key, required this.showId});

  @override
  State<ShowScreen> createState() => _ShowScreenState();
}

class _ShowScreenState extends State<ShowScreen> {
  late final TextEditingController _name;
  late final TextEditingController _target;

  Show get _show => store.shows.firstWhere((s) => s.id == widget.showId);

  /// Null once the show was deleted (the page is about to close).
  Show? get _showOrNull {
    for (final s in store.shows) {
      if (s.id == widget.showId) return s;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: _show.name);
    _target = TextEditingController(text: '${_show.targetMinutes}');
  }

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    super.dispose();
  }

  void _commitFields() {
    final show = _showOrNull;
    if (show == null) return;
    final name = _name.text.trim();
    if (name.isNotEmpty) show.name = name;
    show.targetMinutes = int.tryParse(_target.text) ?? show.targetMinutes;
    store.upsertShow(show);
  }

  Future<void> _pickJokes() async {
    final show = _show;
    final chosen = {...show.jokeIds};
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * 0.75),
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final j in store.jokes)
                  CheckboxListTile(
                    value: chosen.contains(j.id),
                    title: Text(j.text,
                        maxLines: 2, overflow: TextOverflow.ellipsis),
                    subtitle: Text('~${j.estSeconds}s'),
                    onChanged: (on) => setSheet(() {
                      on == true ? chosen.add(j.id) : chosen.remove(j.id);
                    }),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    // Keep existing order, append newly added jokes at the end.
    show.jokeIds = [
      ...show.jokeIds.where(chosen.contains),
      ...chosen.where((id) => !show.jokeIds.contains(id)),
    ];
    store.upsertShow(show);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _commitFields();
        Navigator.of(context).pop();
      },
      child: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final show = _showOrNull;
          if (show == null) return const Scaffold();
          final jokes = store.jokesOfShow(show);
          final totalSec = jokes.fold<int>(0, (s, j) => s + j.estSeconds);
          final totalMin = (totalSec / 60).round();
          final progress = show.targetMinutes == 0
              ? 0.0
              : (totalSec / 60 / show.targetMinutes).clamp(0.0, 1.0);
          final readyCount =
              jokes.where((j) => j.status == JokeStatus.ready).length;

          return Scaffold(
            appBar: AppBar(
              title: Text(show.name),
              actions: [
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: L.t('delete'),
                  onPressed: () {
                    store.deleteShow(show.id);
                    Navigator.of(context).pop();
                  },
                ),
              ],
            ),
            floatingActionButton: FloatingActionButton.extended(
              icon: const Icon(Icons.play_arrow),
              label: Text(L.t('stage')),
              onPressed: jokes.isEmpty
                  ? null
                  : () {
                      _commitFields();
                      Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => StageScreen(
                              jokes: jokes,
                              targetMinutes: show.targetMinutes)));
                    },
            ),
            body: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _name,
                          decoration: InputDecoration(
                              labelText: L.t('showName'),
                              border: const OutlineInputBorder()),
                          onEditingComplete: _commitFields,
                        ),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 110,
                        child: TextField(
                          controller: _target,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                              labelText: L.t('min'),
                              border: const OutlineInputBorder()),
                          onEditingComplete: _commitFields,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LinearProgressIndicator(value: progress, minHeight: 8),
                      const SizedBox(height: 6),
                      Text(
                          '${L.t('ofMin', {
                                'a': '$totalMin',
                                'b': '${show.targetMinutes}'
                              })}  ·  ${L.t('ready_count', {
                                'a': '$readyCount',
                                'b': '${jokes.length}'
                              })}'),
                    ],
                  ),
                ),
                Expanded(
                  child: jokes.isEmpty
                      ? Center(child: Text(L.t('emptyShow')))
                      : ReorderableListView.builder(
                          padding: const EdgeInsets.only(bottom: 88),
                          itemCount: jokes.length,
                          onReorder: (from, to) {
                            if (to > from) to -= 1;
                            // Reorder the visible list (deleted jokes are
                            // already skipped) and store it back as ids.
                            final ids = jokes.map((j) => j.id).toList();
                            ids.insert(to, ids.removeAt(from));
                            show.jokeIds = ids;
                            store.upsertShow(show);
                          },
                          itemBuilder: (context, i) {
                            final j = jokes[i];
                            return ListTile(
                              key: ValueKey(j.id),
                              leading: Text('${i + 1}'),
                              title: Text(j.text,
                                  maxLines: 1, overflow: TextOverflow.ellipsis),
                              subtitle: Text(
                                  '~${j.estSeconds}s · ${L.t(j.status.name)}'),
                              trailing: const Icon(Icons.drag_handle),
                            );
                          },
                        ),
                ),
                TextButton.icon(
                  icon: const Icon(Icons.add),
                  label: Text(L.t('addJokes')),
                  onPressed: _pickJokes,
                ),
                const SizedBox(height: 72),
              ],
            ),
          );
        },
      ),
    );
  }
}
