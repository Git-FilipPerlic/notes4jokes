import 'dart:convert';

import 'package:share_plus/share_plus.dart';

import '../data/store.dart';
import '../l10n/strings.dart';
import '../widgets/month_calendar.dart';
import 'backup.dart';

/// Everything written in the app as one readable text: the freewrite page,
/// the jokes and the calendar. A line of data at the end lets the app import it
/// back exactly.
String buildExport(AppStore store, DateTime now) {
  final out = StringBuffer()
    ..writeln('notes4jokes — ${formatDate(now)} ${formatTime(now)}')
    ..writeln()
    ..writeln('=== ${L.t('freewrite')} ===')
    ..writeln()
    ..writeln(store.scratchpad.trimRight())
    ..writeln()
    ..writeln('=== ${L.t('jokes')} (${store.jokes.length}) ===');

  for (var i = 0; i < store.jokes.length; i++) {
    final j = store.jokes[i];
    final category =
        j.categoryId == null ? null : store.categoryById(j.categoryId!);
    final tags = j.tagIds
        .map((id) => store.tagById(id)?.name)
        .whereType<String>()
        .map((n) => '#$n')
        .join(' ');
    final keywords = j.validKeywords.map(j.keywordText).join(', ');

    out
      ..writeln()
      ..writeln('--- ${i + 1} ---')
      ..writeln([
        formatDate(j.updated),
        L.t(j.status.name),
        if (j.rating > 0) '${j.rating}/5',
      ].join(' · '));
    if (category != null) {
      out.writeln('${L.t('category')}: ${store.categoryLabel(category)}');
    }
    if (tags.isNotEmpty) out.writeln('${L.t('tags')}: $tags');
    if (keywords.isNotEmpty) out.writeln('${L.t('keywords')}: $keywords');
    out
      ..writeln()
      ..writeln(j.text.trimRight());
  }

  if (store.shows.isNotEmpty) {
    out
      ..writeln()
      ..writeln('=== ${L.t('calendar')} ===');
    for (final s in store.shows) {
      final date = s.date;
      out
        ..writeln()
        ..writeln(date == null
            ? s.name
            : '${formatDate(date)} ${formatTime(date)} — ${s.name}');
      final set = store.jokesOfShow(s);
      for (var i = 0; i < set.length; i++) {
        out.writeln('  ${i + 1}. ${set[i].text.trim().split('\n').first}');
      }
    }
  }
  out
    ..writeln()
    ..writeln(backupMarker)
    ..writeln(backupData(store));
  return out.toString();
}

/// Opens the system share sheet with the export as a .txt file, so it can go
/// to mail, Drive, a chat…
Future<void> shareExport(AppStore store) async {
  final now = DateTime.now();
  String two(int n) => n.toString().padLeft(2, '0');
  final name = 'notes4jokes-${now.year}-${two(now.month)}-${two(now.day)}.txt';
  await SharePlus.instance.share(ShareParams(
    files: [
      XFile.fromData(utf8.encode(buildExport(store, now)),
          mimeType: 'text/plain'),
    ],
    fileNameOverrides: [name],
  ));
}
