import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../data/store.dart';
import '../l10n/strings.dart';
import '../models/models.dart';
import '../widgets/ios.dart';
import '../widgets/month_calendar.dart';
import 'show_screen.dart';

/// Calendar of events: the month, what is on the picked day, and what is
/// coming up. Each event keeps its own set list for Stage mode.
class ShowsScreen extends StatefulWidget {
  const ShowsScreen({super.key});

  @override
  State<ShowsScreen> createState() => _ShowsScreenState();
}

class _ShowsScreenState extends State<ShowsScreen> {
  DateTime _selected = dayOf(DateTime.now());

  void _open(String id) => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => ShowScreen(showId: id)));

  void _add() {
    final show = Show(
      id: AppStore.newId(),
      name: L.t('newShow'),
      date: DateTime(_selected.year, _selected.month, _selected.day, 20),
    );
    store.upsertShow(show);
    _open(show.id);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final dated = store.shows.where((s) => s.date != null).toList()
          ..sort((a, b) => a.date!.compareTo(b.date!));
        final onDay = dated.where((s) => dayOf(s.date!) == _selected).toList();
        final today = dayOf(DateTime.now());
        final upcoming = dated
            .where((s) => !s.date!.isBefore(today) && !onDay.contains(s))
            .toList();
        // Shows made before events had dates.
        final undated = store.shows.where((s) => s.date == null).toList();

        return Scaffold(
          appBar: AppBar(
            title: Text(L.t('calendar')),
            actions: [
              IconButton(
                icon: const Icon(CupertinoIcons.add),
                tooltip: L.t('newShow'),
                onPressed: _add,
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Card12(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: MonthCalendar(
                  selected: _selected,
                  marked: {for (final s in dated) dayOf(s.date!)},
                  onSelected: (d) => setState(() => _selected = d),
                ),
              ),
              _header(formatDate(_selected)),
              if (onDay.isEmpty)
                Card12(
                  child: ListTile(
                    title: Text(L.t('noEvents')),
                    trailing: const Icon(CupertinoIcons.add),
                    onTap: _add,
                  ),
                )
              else
                for (final s in onDay) _event(s, formatTime(s.date!)),
              if (upcoming.isNotEmpty) _header(L.t('upcoming')),
              for (final s in upcoming)
                _event(s, '${formatDate(s.date!)}  ${formatTime(s.date!)}'),
              if (undated.isNotEmpty) _header(L.t('noDate')),
              for (final s in undated) _event(s, null),
            ],
          ),
        );
      },
    );
  }

  Widget _header(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(32, 14, 16, 2),
        child: Text(text,
            style: TextStyle(
                fontSize: 13,
                color: Theme.of(context).colorScheme.onSurfaceVariant)),
      );

  Widget _event(Show s, String? when) {
    return Card12(
      child: ListTile(
        title: Text(s.name),
        subtitle: when == null ? null : Text(when),
        trailing: const Icon(CupertinoIcons.chevron_forward, size: 18),
        onTap: () => _open(s.id),
      ),
    );
  }
}
