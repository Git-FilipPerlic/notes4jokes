import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/stage_directions.dart';

enum _MarkerKind { keyword, direction }

class _Marker {
  final int start;
  final int end;
  final _MarkerKind kind;
  _Marker(this.start, this.end, this.kind);
}

/// A text controller that paints marked keywords with a highlight and keeps
/// their offsets correct while the user edits the text around them.
class KeywordController extends TextEditingController {
  KeywordController({super.text}) {
    _prev = text;
    addListener(_onChange);
  }

  List<KeywordRange> ranges = [];
  Color highlight = const Color(0x66FF8A65);
  late String _prev;

  void _onChange() {
    if (text == _prev) return; // selection-only change
    ranges = shiftRanges(_prev, text, ranges);
    _prev = text;
  }

  /// Recomputes keyword offsets after [oldText] became [newText].
  /// Keywords inside the edited region are dropped; the rest are shifted.
  static List<KeywordRange> shiftRanges(
      String oldText, String newText, List<KeywordRange> ranges) {
    var p = 0;
    final maxP =
        oldText.length < newText.length ? oldText.length : newText.length;
    while (p < maxP && oldText[p] == newText[p]) {
      p++;
    }
    var s = 0;
    final maxS = maxP - p;
    while (s < maxS &&
        oldText[oldText.length - 1 - s] == newText[newText.length - 1 - s]) {
      s++;
    }
    final oldEditEnd = oldText.length - s;
    final delta = newText.length - oldText.length;
    final out = <KeywordRange>[];
    for (final r in ranges) {
      if (r.end <= p) {
        out.add(r);
      } else if (r.start >= oldEditEnd) {
        out.add(KeywordRange(r.start + delta, r.end + delta));
      }
      // overlapping the edit: dropped
    }
    return out;
  }

  /// Marks the current selection as a keyword (replacing overlapping marks).
  bool markSelection() {
    final sel = selection;
    if (!sel.isValid || sel.isCollapsed) return false;
    final a = sel.start, b = sel.end;
    ranges = [
      ...ranges.where((r) => r.end <= a || r.start >= b),
      KeywordRange(a, b),
    ]..sort((x, y) => x.start.compareTo(y.start));
    notifyListeners();
    return true;
  }

  /// Removes marks touching the selection or the cursor.
  void unmarkSelection() {
    final sel = selection;
    if (!sel.isValid) return;
    final a = sel.start, b = sel.end;
    ranges = ranges
        .where((r) => a == b
            ? !(a >= r.start && a <= r.end)
            : (r.end <= a || r.start >= b))
        .toList();
    notifyListeners();
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final spans = <InlineSpan>[];
    var pos = 0;
    final sorted = [...ranges]..sort((a, b) => a.start.compareTo(b.start));

    // Bracket stage-direction tags, skipped where they overlap a keyword.
    final directions = bracketTag
        .allMatches(text)
        .where((m) => !sorted.any((r) => m.start < r.end && r.start < m.end))
        .map((m) => _Marker(m.start, m.end, _MarkerKind.direction));

    final markers = <_Marker>[
      for (final r in sorted) _Marker(r.start, r.end, _MarkerKind.keyword),
      ...directions,
    ]..sort((a, b) => a.start.compareTo(b.start));

    for (final m in markers) {
      if (m.start < pos || m.end > text.length) continue;
      if (m.start > pos)
        spans.add(TextSpan(text: text.substring(pos, m.start)));
      if (m.kind == _MarkerKind.keyword) {
        spans.add(TextSpan(
          text: text.substring(m.start, m.end),
          style: TextStyle(
              backgroundColor: highlight, fontWeight: FontWeight.bold),
        ));
      } else {
        final label = text.substring(m.start + 1, m.end - 1);
        final emoji = emojiForDirection(label);
        spans.add(TextSpan(
          text: emoji == null
              ? text.substring(m.start, m.end)
              : '$emoji ${text.substring(m.start, m.end)}',
          style: const TextStyle(
            color: Color(0xFF3A78D8),
            fontStyle: FontStyle.italic,
            fontWeight: FontWeight.w600,
          ),
        ));
      }
      pos = m.end;
    }
    if (pos < text.length) spans.add(TextSpan(text: text.substring(pos)));
    return TextSpan(style: style, children: spans);
  }

  @override
  void dispose() {
    removeListener(_onChange);
    super.dispose();
  }
}
