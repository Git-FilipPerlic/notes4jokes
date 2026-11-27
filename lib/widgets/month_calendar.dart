import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import 'ios.dart';

/// Midnight of [d], so dates can be compared by day.
DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

String _two(int n) => n.toString().padLeft(2, '0');

String formatDate(DateTime d) => L.isRtl
    ? '${d.day}/${d.month}/${d.year}'
    : '${d.day}.${d.month}.${d.year}.';

String formatTime(DateTime d) => '${_two(d.hour)}:${_two(d.minute)}';

/// Lists in the translations may use the Latin or the Arabic comma.
final _comma = RegExp('[,\u060C]');

/// A flat month grid, Monday first, with a dot under days that have events.
class MonthCalendar extends StatefulWidget {
  final DateTime selected;
  final Set<DateTime> marked; // days (see dayOf)
  final ValueChanged<DateTime> onSelected;
  const MonthCalendar({
    super.key,
    required this.selected,
    required this.onSelected,
    this.marked = const {},
  });

  @override
  State<MonthCalendar> createState() => _MonthCalendarState();
}

class _MonthCalendarState extends State<MonthCalendar> {
  late DateTime _month = DateTime(widget.selected.year, widget.selected.month);

  void _move(int by) =>
      setState(() => _month = DateTime(_month.year, _month.month + by));

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final months = L.t('months').split(_comma);
    final leading = _month.weekday - 1;
    final length = DateTime(_month.year, _month.month + 1, 0).day;
    final weeks = ((leading + length) / 7).ceil();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            const SizedBox(width: 12),
            Expanded(
              child: Text('${months[_month.month - 1]} ${_month.year}',
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w600)),
            ),
            IconButton(
              icon: Icon(chevronBack, color: scheme.primary),
              onPressed: () => _move(-1),
            ),
            IconButton(
              icon: Icon(chevronForward, color: scheme.primary),
              onPressed: () => _move(1),
            ),
          ],
        ),
        Row(
          children: [
            for (final name in L.t('weekdays').split(_comma))
              Expanded(
                child: Text(name,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 12, color: scheme.onSurfaceVariant)),
              ),
          ],
        ),
        for (var week = 0; week < weeks; week++)
          Row(
            children: [
              for (var weekday = 0; weekday < 7; weekday++)
                Expanded(child: _day(week * 7 + weekday - leading + 1, length)),
            ],
          ),
        const SizedBox(height: 6),
      ],
    );
  }

  Widget _day(int number, int length) {
    if (number < 1 || number > length) return const SizedBox(height: 46);
    final scheme = Theme.of(context).colorScheme;
    final day = DateTime(_month.year, _month.month, number);
    final selected = day == dayOf(widget.selected);
    final today = day == dayOf(DateTime.now());
    return InkResponse(
      onTap: () => widget.onSelected(day),
      child: SizedBox(
        height: 46,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? scheme.primary : null,
              ),
              child: Text(
                '$number',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: today ? FontWeight.w700 : FontWeight.w400,
                  color: selected
                      ? scheme.onPrimary
                      : today
                          ? scheme.primary
                          : scheme.onSurface,
                ),
              ),
            ),
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.marked.contains(day) ? scheme.primary : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
