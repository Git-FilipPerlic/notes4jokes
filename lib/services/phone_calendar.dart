import 'package:add_2_calendar/add_2_calendar.dart';

/// A joke as an entry for the phone's calendar: the first line is the title,
/// the whole text goes into the notes. It starts at 20:00, like events made in
/// the app; the time can be changed in the system window.
Event calendarEvent(String text, DateTime day) {
  final full = text.trim();
  final line = full.split('\n').first.trim();
  // Counted in runes, so an emoji is never cut in half.
  final title = line.runes.length <= 80
      ? line
      : '${String.fromCharCodes(line.runes.take(79))}…';
  final start = DateTime(day.year, day.month, day.day, 20);
  return Event(
    title: title,
    description: full,
    startDate: start,
    endDate: start.add(const Duration(hours: 1)),
  );
}

/// Opens the system's "new event" window, filled in. Nothing is written until
/// the user confirms there. On iOS the result is false if they cancel; on
/// Android it is false only if no calendar app could be opened.
Future<bool> addToPhoneCalendar(String text, DateTime day) =>
    Add2Calendar.addEvent2Cal(calendarEvent(text, day));
