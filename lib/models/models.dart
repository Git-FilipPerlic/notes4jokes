import 'dart:math';

/// A highlighted keyword inside a joke's text (character offsets).
class KeywordRange {
  final int start;
  final int end;
  const KeywordRange(this.start, this.end);

  Map<String, dynamic> toJson() => {'s': start, 'e': end};
  factory KeywordRange.fromJson(Map<String, dynamic> j) =>
      KeywordRange(j['s'] as int, j['e'] as int);
}

enum JokeStatus { rough, tested, ready }

class Tag {
  final String id;
  String name;
  Tag({required this.id, required this.name});

  Map<String, dynamic> toJson() => {'id': id, 'name': name};
  factory Tag.fromJson(Map<String, dynamic> j) =>
      Tag(id: j['id'] as String, name: j['name'] as String);
}

/// A recorded take of a joke: a local audio file plus when it was made.
/// Recording was removed from the app; the entries are still loaded and saved
/// so that takes made earlier are not dropped from the stored data.
class Recording {
  final String id;
  final String path;
  final DateTime created;
  final int durationMs;

  Recording({
    required this.id,
    required this.path,
    required this.created,
    this.durationMs = 0,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'path': path,
        'created': created.toIso8601String(),
        'duration': durationMs,
      };

  factory Recording.fromJson(Map<String, dynamic> j) => Recording(
        id: j['id'] as String,
        path: j['path'] as String,
        created: DateTime.tryParse((j['created'] as String?) ?? '') ??
            DateTime.now(),
        durationMs: (j['duration'] as int?) ?? 0,
      );
}

/// The broad subject of a joke, e.g. "Personal", "Society". Unlike tags (many
/// per joke), a joke has at most one category.
class JokeCategory {
  final String id;
  String name;
  JokeCategory({required this.id, required this.name});

  static const presetPrefix = 'preset-';

  /// Predefined categories are shown translated and can't be deleted.
  bool get isPreset => id.startsWith(presetPrefix);

  Map<String, dynamic> toJson() => {'id': id, 'name': name};
  factory JokeCategory.fromJson(Map<String, dynamic> j) =>
      JokeCategory(id: j['id'] as String, name: j['name'] as String);
}

class Joke {
  final String id;
  String text;
  List<KeywordRange> keywords;
  Set<String> tagIds;
  String? categoryId;
  int rating; // 0..5
  JokeStatus status;
  DateTime updated;
  List<Recording> recordings;

  Joke({
    required this.id,
    this.text = '',
    List<KeywordRange>? keywords,
    Set<String>? tagIds,
    this.categoryId,
    this.rating = 0,
    this.status = JokeStatus.rough,
    DateTime? updated,
    List<Recording>? recordings,
  })  : keywords = keywords ?? [],
        tagIds = tagIds ?? {},
        updated = updated ?? DateTime.now(),
        recordings = recordings ?? [];

  int get wordCount {
    final t = text.trim();
    return t.isEmpty ? 0 : t.split(RegExp(r'\s+')).length;
  }

  /// Estimated telling time. ~140 words/min is about 2.3 words/second.
  /// Later this can be replaced by real timings from recorded sets.
  int get estSeconds => max(5, (wordCount / 2.3).round());

  /// Keyword ranges that are still valid for the current text, sorted.
  List<KeywordRange> get validKeywords {
    final list = keywords
        .where((k) => k.start >= 0 && k.end <= text.length && k.start < k.end)
        .toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    return list;
  }

  String keywordText(KeywordRange r) => text.substring(r.start, r.end);

  /// The full sentence that contains the keyword (for tap-to-expand on stage).
  String sentenceOf(KeywordRange r) {
    for (final m in RegExp(r'[^.!?؟۔\n]+[.!?؟۔]*').allMatches(text)) {
      if (r.start >= m.start && r.start < m.end) {
        return m.group(0)!.trim();
      }
    }
    return text.trim();
  }

  /// Fallback cue when no keywords were marked: the first few words.
  String get fallbackCue {
    final words = text.trim().split(RegExp(r'\s+'));
    return words.take(5).join(' ') + (words.length > 5 ? '…' : '');
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'kw': keywords.map((k) => k.toJson()).toList(),
        'tags': tagIds.toList(),
        'category': categoryId,
        'rating': rating,
        'status': status.index,
        'updated': updated.toIso8601String(),
        'recordings': recordings.map((r) => r.toJson()).toList(),
      };

  factory Joke.fromJson(Map<String, dynamic> j) => Joke(
        id: j['id'] as String,
        text: (j['text'] as String?) ?? '',
        keywords: ((j['kw'] as List?) ?? [])
            .map((e) => KeywordRange.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        tagIds: ((j['tags'] as List?) ?? []).map((e) => e as String).toSet(),
        categoryId: j['category'] as String?,
        rating: (j['rating'] as int?) ?? 0,
        recordings: ((j['recordings'] as List?) ?? [])
            .map((e) => Recording.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        status: JokeStatus.values[(j['status'] as int?) ?? 0],
        updated: DateTime.tryParse((j['updated'] as String?) ?? '') ??
            DateTime.now(),
      );
}

/// A show works like a playlist: a joke can be in several shows.
class Show {
  final String id;
  String name;
  int targetMinutes;
  List<String> jokeIds;
  DateTime? date; // when the event is; null on old entries

  Show({
    required this.id,
    required this.name,
    this.targetMinutes = 60,
    List<String>? jokeIds,
    this.date,
  }) : jokeIds = jokeIds ?? [];

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'target': targetMinutes,
        'jokes': jokeIds,
        'date': date?.toIso8601String(),
      };

  factory Show.fromJson(Map<String, dynamic> j) => Show(
        id: j['id'] as String,
        name: j['name'] as String,
        targetMinutes: (j['target'] as int?) ?? 60,
        date: DateTime.tryParse((j['date'] as String?) ?? ''),
        jokeIds: ((j['jokes'] as List?) ?? []).map((e) => e as String).toList(),
      );
}
