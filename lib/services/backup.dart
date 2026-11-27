import 'dart:convert';

import '../data/store.dart';
import '../l10n/strings.dart';
import '../models/models.dart';

/// Separates the readable part of an export from the data the import reads.
/// It is one line of JSON after this one. Never translate or change it, or
/// older backups stop being recognised.
const backupMarker = '=== notes4jokes backup v1 ===';

/// What an export file holds.
class Backup {
  final List<Joke> jokes;
  final List<Tag> tags;
  final List<JokeCategory> categories;
  final List<Show> shows;
  final String page; // the freewrite page

  /// Read back from the readable text of an export made before the data line
  /// existed, so some details are missing.
  final bool textOnly;

  Backup({
    required this.jokes,
    required this.tags,
    required this.categories,
    required this.shows,
    required this.page,
    this.textOnly = false,
  });

  bool get isEmpty => jokes.isEmpty && shows.isEmpty && page.trim().isEmpty;
}

/// The data line that [parseBackup] reads.
String backupData(AppStore store) => jsonEncode({
      'jokes': store.jokes.map((e) => e.toJson()).toList(),
      'tags': store.tags.map((e) => e.toJson()).toList(),
      'categories': store.categories.map((e) => e.toJson()).toList(),
      'shows': store.shows.map((e) => e.toJson()).toList(),
      'scratchpad': store.scratchpad,
    });

/// Reads an exported file. Throws [FormatException] if it isn't one, or if it
/// is damaged; nothing is returned half-read.
Backup parseBackup(String file) {
  final text = file.replaceFirst('﻿', '').replaceAll('\r\n', '\n');
  if (!text.startsWith('notes4jokes — ')) {
    throw const FormatException('Not a notes4jokes export');
  }
  final at = text.lastIndexOf('\n$backupMarker\n');
  try {
    final backup = at < 0
        ? _fromText(text)
        : _fromData(text.substring(at + backupMarker.length + 2).trim());
    if (backup.isEmpty) throw const FormatException('Nothing to import');
    return backup;
  } on FormatException {
    rethrow;
  } catch (e) {
    // Wrong types or missing fields inside the data.
    throw FormatException('Damaged export: $e');
  }
}

Backup _fromData(String line) {
  final m = jsonDecode(line) as Map<String, dynamic>;
  List<T> list<T>(String key, T Function(Map<String, dynamic>) read) => [
        for (final e in m[key] as List) read(Map<String, dynamic>.from(e)),
      ];
  return Backup(
    jokes: list('jokes', Joke.fromJson),
    tags: list('tags', Tag.fromJson),
    categories: list('categories', JokeCategory.fromJson),
    shows: list('shows', Show.fromJson),
    page: m['scratchpad'] as String,
  );
}

// ---- exports without the data line ----

final _date = RegExp(r'(\d{1,2})[./](\d{1,2})[./](\d{4})\.?');
final _eventLine = RegExp(
    r'^(\d{1,2}[./]\d{1,2}[./]\d{4}\.?) (\d\d):(\d\d) — (.*)$',
    dotAll: true);
final _setLine = RegExp(r'^  \d+\. (.*)$');

DateTime? _readDate(String s, [int hour = 0, int minute = 0]) {
  final m = _date.firstMatch(s);
  return m == null
      ? null
      : DateTime(
          int.parse(m[3]!), int.parse(m[2]!), int.parse(m[1]!), hour, minute);
}

/// Reads the readable layout written by `buildExport`, in whichever language
/// the app was set to at the time.
Backup _fromText(String text) {
  for (final lang in L.languages.keys) {
    String t(String key) => L.tIn(lang, key);
    final pageHead = '\n=== ${t('freewrite')} ===\n';
    final jokesHead =
        RegExp('\n=== ${RegExp.escape(t('jokes'))} \\((\\d+)\\) ===(?=\n|\$)');
    final pageAt = text.indexOf(pageHead);
    if (pageAt < 0) continue;
    final heads = jokesHead.allMatches(text, pageAt).toList();
    if (heads.isEmpty) continue;
    final head = heads.last;
    final page = text.substring(pageAt + pageHead.length, head.start).trim();

    var body = text.substring(head.end);
    var calendar = '';
    final calendarHead = '\n\n=== ${t('calendar')} ===\n';
    final calendarAt = body.lastIndexOf(calendarHead);
    if (calendarAt >= 0) {
      calendar = body.substring(calendarAt + calendarHead.length);
      body = body.substring(0, calendarAt);
    }

    final tags = <String, Tag>{};
    final categories = <String, JokeCategory>{};
    final jokes = <Joke>[];
    final count = int.parse(head[1]!);
    var from = 0;
    for (var n = 1; n <= count; n++) {
      final mark = '\n--- $n ---\n';
      final start = body.indexOf(mark, from);
      if (start < 0) throw FormatException('Joke $n is missing');
      from = start + mark.length;
      var end = n == count ? -1 : body.indexOf('\n\n--- ${n + 1} ---\n', from);
      if (end < 0) end = body.length;
      jokes.add(_readJoke(body.substring(from, end), lang, tags, categories));
    }

    return Backup(
      jokes: jokes,
      tags: tags.values.toList(),
      categories: categories.values.toList(),
      shows: _readEvents(calendar, jokes),
      page: page,
      textOnly: true,
    );
  }
  throw const FormatException('Unknown layout');
}

/// One joke: a line with date, status and rating, optional lines for category,
/// tags and keywords, an empty line, then the text.
Joke _readJoke(String block, String lang, Map<String, Tag> tags,
    Map<String, JokeCategory> categories) {
  String t(String key) => L.tIn(lang, key);
  final gap = block.indexOf('\n\n');
  if (gap < 0) throw const FormatException('Joke without text');
  final lines = block.substring(0, gap).split('\n');
  final text = block.substring(gap + 2).trimRight();
  final joke = Joke(id: AppStore.newId(), text: text);

  final meta = lines.first.split(' · ');
  joke.updated = _readDate(meta.first) ?? joke.updated;
  for (final part in meta.skip(1)) {
    for (final s in JokeStatus.values) {
      if (part == t(s.name)) joke.status = s;
    }
    final rating = RegExp(r'^([1-5])/5$').firstMatch(part);
    if (rating != null) joke.rating = int.parse(rating[1]!);
  }

  for (final line in lines.skip(1)) {
    String? value(String key) => line.startsWith('${t(key)}: ')
        ? line.substring(t(key).length + 2)
        : null;
    final category = value('category');
    final tagList = value('tags');
    final keywords = value('keywords');
    if (category != null) {
      final preset = AppStore.presetCategories
          .map((k) => '${JokeCategory.presetPrefix}$k')
          .where((id) => t(id) == category)
          .firstOrNull;
      final c = categories.putIfAbsent(category,
          () => JokeCategory(id: preset ?? AppStore.newId(), name: category));
      joke.categoryId = c.id;
    } else if (tagList != null) {
      for (final name in tagList.split(RegExp(r'(?:^| )#'))) {
        if (name.isEmpty) continue;
        joke.tagIds.add(tags
            .putIfAbsent(name, () => Tag(id: AppStore.newId(), name: name))
            .id);
      }
    } else if (keywords != null) {
      var after = 0;
      for (final word in keywords.split(', ')) {
        var i = text.indexOf(word, after);
        if (i < 0) i = text.indexOf(word);
        if (i < 0 || word.isEmpty) continue;
        joke.keywords.add(KeywordRange(i, i + word.length));
        after = i + word.length;
      }
    }
  }
  return joke;
}

/// Events list their set only by the first line of each joke.
List<Show> _readEvents(String calendar, List<Joke> jokes) {
  final shows = <Show>[];
  for (final block in calendar.split('\n\n')) {
    final lines = block.trim().isEmpty
        ? const <String>[]
        : block.replaceFirst(RegExp(r'^\n+'), '').trimRight().split('\n');
    if (lines.isEmpty) continue;
    final m = _eventLine.firstMatch(lines.first);
    final show = Show(
      id: AppStore.newId(),
      name: m == null ? lines.first : m[4]!,
      date: m == null
          ? null
          : _readDate(m[1]!, int.parse(m[2]!), int.parse(m[3]!)),
    );
    for (final line in lines.skip(1)) {
      final title = _setLine.firstMatch(line)?[1]?.trim();
      final joke = jokes
          .where((j) =>
              j.text.trim().split('\n').first.trim() == title &&
              !show.jokeIds.contains(j.id))
          .firstOrNull;
      if (joke != null) show.jokeIds.add(joke.id);
    }
    shows.add(show);
  }
  return shows;
}
