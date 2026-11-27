import 'dart:math';

import 'text_tools.dart';

String _norm(String s) => foldForSearch(s)
    .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ')
    .trim();

int _levenshtein(String a, String b) {
  if (a == b) return 0;
  if (a.isEmpty) return b.length;
  if (b.isEmpty) return a.length;
  var prev = List<int>.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final cur = List<int>.filled(b.length + 1, 0);
    cur[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final cost = a[i - 1] == b[j - 1] ? 0 : 1;
      cur[j] = min(min(cur[j - 1] + 1, prev[j] + 1), prev[j - 1] + cost);
    }
    prev = cur;
  }
  return prev[b.length];
}

/// Cheap on-device check: are two tag names probably the same thing?
/// Catches typos, plurals and "airport" / "airports". Synonyms such as
/// "airport" / "travel" need embeddings and can be added later behind
/// this same function.
bool tagsSimilar(String a, String b) {
  final x = _norm(a);
  final y = _norm(b);
  if (x.isEmpty || y.isEmpty) return false;
  if (x == y) return true;
  final similarity = 1 - _levenshtein(x, y) / max(x.length, y.length);
  if (similarity >= 0.75) return true;
  if (x.length >= 4 && y.length >= 4 && (x.contains(y) || y.contains(x))) {
    return true;
  }
  return false;
}
