import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show ThemeMode;
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/strings.dart';
import '../models/models.dart';
import '../services/backup.dart';
import '../services/tag_similarity.dart';
import '../widgets/month_calendar.dart' show dayOf;

/// Single app-wide store. Plain ChangeNotifier + JSON in shared_preferences,
/// so the prototype needs no code generation. Swap for drift/isar later
/// without touching the screens (they only use this API).
class AppStore extends ChangeNotifier {
  static const _key = 'notes4jokes.v1';

  /// The freewrite page has its own entry, so nothing that happens to the rest
  /// of the data can take it along.
  static const _scratchKey = 'notes4jokes.scratchpad';

  static const presetCategories = [
    'personal',
    'society',
    'dark',
    'relationships',
    'abstract',
    'family',
    'work',
    'politics',
    'everyday',
    'travel',
    'health',
    'money',
  ];

  final List<Joke> jokes = [];
  final List<Tag> tags = [];
  final List<JokeCategory> categories = [];
  final List<Show> shows = [];
  String _lang = 'sr';
  int _vibrateBeforeEndSec = 120; // 0 = off
  int _pomodoroWorkMin = 25;
  int _pomodoroShortBreakMin = 5;
  int _pomodoroLongBreakMin = 15;
  int _pomodoroCyclesBeforeLong = 4;
  String _scratchpad = '';
  double _followAlongFontSize = 32;
  ThemeMode _themeMode = ThemeMode.light;
  bool _hasPresets = false;

  String get lang => _lang;
  ThemeMode get themeMode => _themeMode;
  String get scratchpad => _scratchpad;
  double get followAlongFontSize => _followAlongFontSize;
  int get vibrateBeforeEndSec => _vibrateBeforeEndSec;
  int get pomodoroWorkMin => _pomodoroWorkMin;
  int get pomodoroShortBreakMin => _pomodoroShortBreakMin;
  int get pomodoroLongBreakMin => _pomodoroLongBreakMin;
  int get pomodoroCyclesBeforeLong => _pomodoroCyclesBeforeLong;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    var readable = true;
    if (raw != null) {
      try {
        final m = jsonDecode(raw) as Map<String, dynamic>;
        _lang = (m['lang'] as String?) ?? 'sr';
        _hasPresets = (m['hasPresets'] as bool?) ?? false;
        _vibrateBeforeEndSec = (m['vibrateBeforeEndSec'] as int?) ?? 120;
        _pomodoroWorkMin = (m['pomodoroWorkMin'] as int?) ?? 25;
        _pomodoroShortBreakMin = (m['pomodoroShortBreakMin'] as int?) ?? 5;
        _pomodoroLongBreakMin = (m['pomodoroLongBreakMin'] as int?) ?? 15;
        _pomodoroCyclesBeforeLong =
            (m['pomodoroCyclesBeforeLong'] as int?) ?? 4;
        _scratchpad = (m['scratchpad'] as String?) ?? '';
        _followAlongFontSize =
            (m['followAlongFontSize'] as num?)?.toDouble() ?? 32;
        _themeMode =
            ThemeMode.values.asNameMap()[m['themeMode']] ?? ThemeMode.light;
        jokes
          ..clear()
          ..addAll(((m['jokes'] as List?) ?? [])
              .map((e) => Joke.fromJson(Map<String, dynamic>.from(e))));
        tags
          ..clear()
          ..addAll(((m['tags'] as List?) ?? [])
              .map((e) => Tag.fromJson(Map<String, dynamic>.from(e))));
        categories
          ..clear()
          ..addAll(((m['categories'] as List?) ?? [])
              .map((e) => JokeCategory.fromJson(Map<String, dynamic>.from(e))));
        shows
          ..clear()
          ..addAll(((m['shows'] as List?) ?? [])
              .map((e) => Show.fromJson(Map<String, dynamic>.from(e))));
      } catch (_) {
        // Corrupt data: start empty rather than crash, and don't write over it.
        readable = false;
        // The next save replaces the main entry; keep what was there.
        await prefs.setString('$_key.unreadable', raw);
      }
    }
    final page = prefs.getString(_scratchKey);
    if (page != null) {
      _scratchpad = _decodePage(page);
    } else if (_scratchpad.isNotEmpty) {
      await prefs.setString(_scratchKey, jsonEncode(_scratchpad));
    }
    L.lang = _lang;
    if (readable && !_hasPresets) {
      _addPresetCategories();
      await _save();
    }
    notifyListeners();
  }

  /// The page is stored JSON-encoded: Android's preferences file adds spaces to
  /// a raw string that ends with a line break. Plain text is still accepted.
  static String _decodePage(String stored) {
    try {
      final decoded = jsonDecode(stored);
      if (decoded is String) return decoded;
    } on FormatException {
      // Not encoded.
    }
    return stored;
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode({
        'lang': _lang,
        'hasPresets': _hasPresets,
        'themeMode': _themeMode.name,
        'vibrateBeforeEndSec': _vibrateBeforeEndSec,
        'pomodoroWorkMin': _pomodoroWorkMin,
        'pomodoroShortBreakMin': _pomodoroShortBreakMin,
        'pomodoroLongBreakMin': _pomodoroLongBreakMin,
        'pomodoroCyclesBeforeLong': _pomodoroCyclesBeforeLong,
        'scratchpad': _scratchpad,
        'followAlongFontSize': _followAlongFontSize,
        'jokes': jokes.map((e) => e.toJson()).toList(),
        'tags': tags.map((e) => e.toJson()).toList(),
        'categories': categories.map((e) => e.toJson()).toList(),
        'shows': shows.map((e) => e.toJson()).toList(),
      }),
    );
  }

  /// Runs once. Categories made before the predefined set existed become tags
  /// (or the matching predefined category, if the name is the same).
  void _addPresetCategories() {
    final old = [...categories];
    categories
      ..clear()
      ..addAll([
        for (final key in presetCategories)
          JokeCategory(
              id: '${JokeCategory.presetPrefix}$key',
              name: L.t('${JokeCategory.presetPrefix}$key')),
      ]);
    for (final c in old) {
      final name = c.name.trim().toLowerCase();
      final preset = categories
          .where((p) =>
              L.languages.keys.any((l) => L.tIn(l, p.id).toLowerCase() == name))
          .firstOrNull;
      var tag = tagByName(c.name);
      for (final j in jokes.where((j) => j.categoryId == c.id)) {
        if (preset != null) {
          j.categoryId = preset.id;
          continue;
        }
        if (tag == null) {
          tag = Tag(id: newId(), name: c.name.trim());
          tags.add(tag);
        }
        j.tagIds.add(tag.id);
        j.categoryId = null;
      }
      // A category with no jokes is still kept as a tag.
      if (preset == null && tag == null) {
        tags.add(Tag(id: newId(), name: c.name.trim()));
      }
    }
    _hasPresets = true;
  }

  void _changed() {
    notifyListeners();
    _save();
  }

  static int _idCounter = 0;

  /// Timestamp alone can collide: some platforms (Windows included) don't
  /// give DateTime real microsecond resolution, so two ids made back to back
  /// (e.g. two quick taps on "+") could come out identical and one record
  /// would silently overwrite the other. The counter guarantees uniqueness.
  static String newId() =>
      '${DateTime.now().microsecondsSinceEpoch}-${_idCounter++}';

  // ---- language ----
  void setLang(String lang) {
    _lang = lang;
    L.lang = lang;
    _changed();
  }

  // ---- settings ----
  void setThemeMode(ThemeMode mode) {
    _themeMode = mode;
    _changed();
  }

  void setVibrateBeforeEndSec(int seconds) {
    _vibrateBeforeEndSec = seconds;
    _changed();
  }

  void setPomodoroDurations({
    required int workMin,
    required int shortBreakMin,
    required int longBreakMin,
    required int cyclesBeforeLong,
  }) {
    _pomodoroWorkMin = workMin;
    _pomodoroShortBreakMin = shortBreakMin;
    _pomodoroLongBreakMin = longBreakMin;
    _pomodoroCyclesBeforeLong = cyclesBeforeLong;
    _changed();
  }

  /// No notifyListeners: nothing else needs to react live to every keystroke,
  /// and the whole MaterialApp is wrapped in a ListenableBuilder on [store].
  void setScratchpad(String text) {
    if (text == _scratchpad) return;
    _scratchpad = text;
    SharedPreferences.getInstance()
        .then((prefs) => prefs.setString(_scratchKey, jsonEncode(text)));
  }

  void setFollowAlongFontSize(double size) {
    _followAlongFontSize = size;
    _save();
  }

  // ---- jokes ----
  Joke? jokeById(String id) {
    for (final j in jokes) {
      if (j.id == id) return j;
    }
    return null;
  }

  void upsertJoke(Joke joke) {
    joke.updated = DateTime.now();
    final i = jokes.indexWhere((j) => j.id == joke.id);
    if (i >= 0) {
      jokes[i] = joke;
    } else {
      jokes.insert(0, joke);
    }
    _changed();
  }

  void deleteJoke(String id) {
    jokes.removeWhere((j) => j.id == id);
    for (final s in shows) {
      s.jokeIds.remove(id);
    }
    _changed();
  }

  // ---- tags ----
  Tag? tagById(String id) {
    for (final t in tags) {
      if (t.id == id) return t;
    }
    return null;
  }

  Tag? tagByName(String name) {
    final n = name.trim().toLowerCase();
    for (final t in tags) {
      if (t.name.toLowerCase() == n) return t;
    }
    return null;
  }

  /// Existing tag that looks like [name] (but is not identical), if any.
  Tag? similarTo(String name) {
    for (final t in tags) {
      if (t.name.toLowerCase() == name.trim().toLowerCase()) continue;
      if (tagsSimilar(t.name, name)) return t;
    }
    return null;
  }

  Tag createTag(String name) {
    final existing = tagByName(name);
    if (existing != null) return existing;
    final tag = Tag(id: newId(), name: name.trim());
    tags.add(tag);
    _changed();
    return tag;
  }

  /// All pairs of existing tags that look alike.
  List<List<Tag>> similarPairs() {
    final pairs = <List<Tag>>[];
    for (var i = 0; i < tags.length; i++) {
      for (var j = i + 1; j < tags.length; j++) {
        if (tagsSimilar(tags[i].name, tags[j].name)) {
          pairs.add([tags[i], tags[j]]);
        }
      }
    }
    return pairs;
  }

  /// Move everything tagged [remove] over to [keep], then delete [remove].
  void mergeTags(Tag keep, Tag remove) {
    for (final j in jokes) {
      if (j.tagIds.remove(remove.id)) j.tagIds.add(keep.id);
    }
    tags.removeWhere((t) => t.id == remove.id);
    _changed();
  }

  // ---- categories ----
  JokeCategory? categoryById(String id) {
    for (final c in categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  String categoryLabel(JokeCategory c) => c.isPreset ? L.t(c.id) : c.name;

  JokeCategory createCategory(String name) {
    final n = name.trim();
    for (final c in categories) {
      if (categoryLabel(c).toLowerCase() == n.toLowerCase()) return c;
    }
    final category = JokeCategory(id: newId(), name: n);
    categories.add(category);
    _changed();
    return category;
  }

  void deleteCategory(String id) {
    for (final j in jokes) {
      if (j.categoryId == id) j.categoryId = null;
    }
    categories.removeWhere((c) => c.id == id);
    _changed();
  }

  // ---- shows ----
  void upsertShow(Show show) {
    final i = shows.indexWhere((s) => s.id == show.id);
    if (i >= 0) {
      shows[i] = show;
    } else {
      shows.add(show);
    }
    _changed();
  }

  void deleteShow(String id) {
    shows.removeWhere((s) => s.id == id);
    _changed();
  }

  // ---- import ----
  /// Adds what [backup] holds to what is already here. A joke with the same
  /// text as an existing one is skipped. Nothing existing is changed, except
  /// that an event found in both gets the missing jokes added to its set list,
  /// and a different freewrite page is appended to the current one.
  Future<({int added, int skipped})> mergeBackup(Backup backup) async {
    // Ids used in the file -> ids used here.
    final tagIds = <String, String>{};
    for (final t in backup.tags) {
      var mine = tagByName(t.name);
      if (mine == null) {
        mine = Tag(id: tagById(t.id) == null ? t.id : newId(), name: t.name);
        tags.add(mine);
      }
      tagIds[t.id] = mine.id;
    }

    final categoryIds = <String, String>{};
    for (final c in backup.categories) {
      var mine = c.isPreset
          ? categoryById(c.id)
          : categories
              .where((m) =>
                  categoryLabel(m).toLowerCase() == c.name.trim().toLowerCase())
              .firstOrNull;
      if (mine == null) {
        mine = JokeCategory(
            id: categoryById(c.id) == null ? c.id : newId(), name: c.name);
        categories.add(mine);
      }
      categoryIds[c.id] = mine.id;
    }

    String key(Joke j) => j.text.replaceAll('\r\n', '\n').trim();
    // Only what was here before counts, so equal jokes inside the file stay.
    final existing = {for (final j in jokes) key(j): j.id};
    final jokeIds = <String, String>{};
    var added = 0;
    var skipped = 0;
    for (final j in backup.jokes) {
      final same = existing[key(j)];
      if (same != null) {
        jokeIds[j.id] = same;
        skipped++;
        continue;
      }
      // The same id with other text means it was edited since: keep both.
      final id = jokeById(j.id) == null ? j.id : newId();
      jokeIds[j.id] = id;
      jokes.add(Joke.fromJson({
        ...j.toJson(),
        'id': id,
        'tags': [for (final t in j.tagIds) tagIds[t] ?? t],
        'category': categoryIds[j.categoryId] ?? j.categoryId,
      }));
      added++;
    }

    bool sameTime(DateTime? a, DateTime? b) => a == null || b == null
        ? a == b
        : dayOf(a) == dayOf(b) && a.hour == b.hour && a.minute == b.minute;
    for (final s in backup.shows) {
      final set = [for (final id in s.jokeIds) jokeIds[id] ?? id];
      final mine = shows
          .where((m) => m.name == s.name && sameTime(m.date, s.date))
          .firstOrNull;
      if (mine != null) {
        mine.jokeIds
            .addAll(set.where((id) => !mine.jokeIds.contains(id)).toList());
        continue;
      }
      shows.add(Show.fromJson({
        ...s.toJson(),
        'id': shows.any((m) => m.id == s.id) ? newId() : s.id,
        'jokes': set,
      }));
    }

    final page = backup.page.trim();
    final current = _scratchpad.trim();
    if (current.isEmpty || page.contains(current)) {
      if (page.isNotEmpty) _scratchpad = backup.page;
    } else if (!current.contains(page)) {
      _scratchpad = '${_scratchpad.trimRight()}\n\n${backup.page}';
    }

    await _saveImport();
    return (added: added, skipped: skipped);
  }

  /// Puts what [backup] holds in place of the jokes, tags, categories and
  /// events. Settings stay. An empty page in the file leaves the current one,
  /// because the app never clears it.
  Future<void> replaceWithBackup(Backup backup) async {
    jokes
      ..clear()
      ..addAll(backup.jokes);
    tags
      ..clear()
      ..addAll(backup.tags);
    categories.removeWhere((c) => !c.isPreset);
    categories.addAll(backup.categories.where((c) => !c.isPreset));
    shows
      ..clear()
      ..addAll(backup.shows);
    if (backup.page.trim().isNotEmpty) _scratchpad = backup.page;
    await _saveImport();
  }

  Future<void> _saveImport() async {
    notifyListeners();
    await _save();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_scratchKey, jsonEncode(_scratchpad));
  }

  /// Jokes of a show in running order (skips jokes that were deleted).
  List<Joke> jokesOfShow(Show show) => [
        for (final id in show.jokeIds)
          if (jokeById(id) != null) jokeById(id)!,
      ];
}

final AppStore store = AppStore();
