import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../data/store.dart';
import '../l10n/strings.dart';
import '../models/models.dart';
import '../services/text_tools.dart';
import '../theme.dart';
import '../widgets/ios.dart';
import '../widgets/month_calendar.dart';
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
    show.targetMinutes = parseNumber(_target.text) ?? show.targetMinutes;
    store.upsertShow(show);
  }

  void _setDate(DateTime date) {
    final show = _show..date = date;
    store.upsertShow(show);
  }

  Future<void> _pickDate() async {
    final old = _show.date;
    final day = await showModalBottomSheet<DateTime>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: MonthCalendar(
            selected: old ?? DateTime.now(),
            onSelected: (d) => Navigator.pop(ctx, d),
          ),
        ),
      ),
    );
    if (day == null || !mounted) return;
    _setDate(DateTime(
        day.year, day.month, day.day, old?.hour ?? 20, old?.minute ?? 0));
  }

  Future<void> _pickTime() async {
    final old = _show.date;
    if (old == null) return;
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: SizedBox(
          height: 220,
          child: CupertinoTheme(
            data: CupertinoThemeData(brightness: Theme.of(ctx).brightness),
            child: CupertinoDatePicker(
              mode: CupertinoDatePickerMode.time,
              use24hFormat: true,
              initialDateTime: old,
              onDateTimeChanged: (t) => _setDate(
                  DateTime(old.year, old.month, old.day, t.hour, t.minute)),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _pickJokes() async {
    final show = _show;
    final chosen = {...show.jokeIds};
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * 0.75),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final j in store.jokes)
                        CheckboxListTile(
                          value: chosen.contains(j.id),
                          title: Text(j.text,
                              textDirection: directionOf(j.text),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis),
                          subtitle: Text('~${j.estSeconds}s'),
                          onChanged: (on) => setSheet(() {
                            on == true ? chosen.add(j.id) : chosen.remove(j.id);
                          }),
                        ),
                    ],
                  ),
                ),
                // Stays put under the list, however long it is.
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52)),
                    onPressed: () => Navigator.pop(ctx),
                    child:
                        Text(L.t('add'), style: const TextStyle(fontSize: 17)),
                  ),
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
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _commitFields();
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
                  onPressed: () async {
                    final ok = await confirmDelete(context, L.t('deleteShowQ'));
                    if (!ok || !context.mounted) return;
                    store.deleteShow(show.id);
                    Navigator.of(context).pop();
                  },
                ),
              ],
            ),
            // Side by side in one bar, so neither can cover the other.
            bottomNavigationBar: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(52)),
                        icon: const Icon(Icons.add),
                        label: Text(L.t('addJokes')),
                        onPressed: _pickJokes,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(52)),
                        icon: const Icon(Icons.play_arrow),
                        label: Text(L.t('stage')),
                        onPressed: jokes.isEmpty
                            ? null
                            : () {
                                _commitFields();
                                Navigator.of(context).push(MaterialPageRoute(
                                    builder: (_) => Theme(
                                        data: AppTheme.dark,
                                        child: StageScreen(
                                            jokes: jokes,
                                            targetMinutes:
                                                show.targetMinutes))));
                              },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            body: Column(
              children: [
                Card12(
                  child: Row(
                    children: [
                      Expanded(
                        child: ListTile(
                          leading: const Icon(CupertinoIcons.calendar),
                          title: Text(show.date == null
                              ? L.t('noDate')
                              : formatDate(show.date!)),
                          onTap: _pickDate,
                        ),
                      ),
                      if (show.date != null)
                        TextButton(
                          onPressed: _pickTime,
                          child: Text(formatTime(show.date!),
                              style: const TextStyle(fontSize: 17)),
                        ),
                      const SizedBox(width: 8),
                    ],
                  ),
                ),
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
                      Text('${L.t('ofMin', {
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
                                  textDirection: directionOf(j.text),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis),
                              subtitle: Text(
                                  '~${j.estSeconds}s · ${L.t(j.status.name)}'),
                              trailing: const Icon(Icons.drag_handle),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
