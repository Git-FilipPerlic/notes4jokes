import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/strings.dart';
import '../models/models.dart';
import '../services/tag_similarity.dart';

/// Single app-wide store. Plain ChangeNotifier + JSON in shared_preferences,
/// so the prototype needs no code generation. Swap for drift/isar later
/// without touching the screens (they only use this API).
class AppStore extends ChangeNotifier {
  static const _key = 'notes4jokes.v1';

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

  String get lang => _lang;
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
    if (raw != null) {
      try {
        final m = jsonDecode(raw) as Map<String, dynamic>;
        _lang = (m['lang'] as String?) ?? 'sr';
        _vibrateBeforeEndSec = (m['vibrateBeforeEndSec'] as int?) ?? 120;
        _pomodoroWorkMin = (m['pomodoroWorkMin'] as int?) ?? 25;
        _pomodoroShortBreakMin = (m['pomodoroShortBreakMin'] as int?) ?? 5;
        _pomodoroLongBreakMin = (m['pomodoroLongBreakMin'] as int?) ?? 15;
        _pomodoroCyclesBeforeLong =
            (m['pomodoroCyclesBeforeLong'] as int?) ?? 4;
        _scratchpad = (m['scratchpad'] as String?) ?? '';
        _followAlongFontSize =
            (m['followAlongFontSize'] as num?)?.toDouble() ?? 32;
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
        // Corrupt data: start empty rather than crash.
      }
    }
    L.lang = _lang;
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode({
        'lang': _lang,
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
    _scratchpad = text;
    _save();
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

  JokeCategory createCategory(String name) {
    final n = name.trim();
    for (final c in categories) {
      if (c.name.toLowerCase() == n.toLowerCase()) return c;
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

  /// Jokes of a show in running order (skips jokes that were deleted).
  List<Joke> jokesOfShow(Show show) => [
        for (final id in show.jokeIds)
          if (jokeById(id) != null) jokeById(id)!,
      ];
}

final AppStore store = AppStore();
