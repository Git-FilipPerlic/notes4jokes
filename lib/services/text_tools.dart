import 'package:flutter/widgets.dart';

import '../l10n/strings.dart';

final _rtlLetter = RegExp(
    r'[\u0590-\u05FF\u0620-\u064A\u066E-\u06D3\u0750-\u077F\u08A0-\u08C9\uFB1D-\uFDFF\uFE70-\uFEFC]');
final _letter = RegExp(r'\p{L}', unicode: true);

/// Writing direction of a text, taken from its first letter, whatever the
/// language of the app is. Null (no letters yet) means: follow the app.
TextDirection? directionOf(String text) {
  final first = _letter.firstMatch(text)?.group(0);
  if (first == null) return null;
  return _rtlLetter.hasMatch(first) ? TextDirection.rtl : TextDirection.ltr;
}

/// Lower case, and for Arabic: no vowel marks or stretching, and one form for
/// letters that people type interchangeably.
String foldForSearch(String s) => s
    .toLowerCase()
    .replaceAll(RegExp(r'[\u0640\u064B-\u065F\u0670]'), '')
    .replaceAll(RegExp(r'[\u0622\u0623\u0625\u0671]'), '\u0627')
    .replaceAll('\u0649', '\u064A')
    .replaceAll('\u0629', '\u0647');

/// A number as typed on any keyboard, including Arabic and Persian digits.
int? parseNumber(String s) => int.tryParse(s.trim().replaceAllMapped(
    RegExp(r'[\u0660-\u0669\u06F0-\u06F9]'),
    (m) => '${m[0]!.codeUnitAt(0) & 0xF}'));

/// "#name". In a right-to-left app it is isolated, so that the # stays on the
/// correct side of both Latin and Arabic names.
String tagLabel(String name) => L.isRtl ? '\u2068#$name\u2069' : '#$name';

/// Rebuilds a text field so that its direction follows what is typed in it.
class AutoDirection extends StatelessWidget {
  final TextEditingController controller;
  final Widget Function(TextDirection? direction) builder;
  const AutoDirection(
      {super.key, required this.controller, required this.builder});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: controller,
        builder: (_, value, __) => builder(directionOf(value.text)),
      );
}
