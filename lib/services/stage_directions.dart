/// Bracketed inline stage directions, e.g. `[smiles]`, `[dublji glas]`,
/// `[korak unazad]`. Typed straight into the joke text, no special UI.
final RegExp bracketTag = RegExp(r'\[([^\[\]]+)\]');

/// Word/phrase -> emoji, sr and en mixed since either can show up in text.
const Map<String, String> _stageEmoji = {
  'smile': '🙂',
  'smiles': '🙂',
  'osmeh': '🙂',
  'osmehne': '🙂',
  'laugh': '😂',
  'smeh': '😂',
  'smeje': '😂',
  'wink': '😉',
  'namigne': '😉',
  'namigu': '😉',
  'point': '👉',
  'pokazuje': '👉',
  'pokaz': '👉',
  'walk': '🚶',
  'hoda': '🚶',
  'korak': '🚶',
  'dance': '💃',
  'ples': '💃',
  'shrug': '🤷',
  'sleže': '🤷',
  'slegne': '🤷',
  'whisper': '🤫',
  'šapat': '🤫',
  'sapat': '🤫',
  'shout': '📢',
  'vič': '📢',
  'vikn': '📢',
  'cry': '😢',
  'plač': '😢',
  'plac': '😢',
  'sad': '😢',
  'tužno': '😢',
  'angry': '😠',
  'ljut': '😠',
  'deep voice': '🎙️',
  'dublji glas': '🎙️',
  'glas': '🎙️',
  'pause': '⏸️',
  'pauza': '⏸️',
  'zastane': '⏸️',
  'zastoj': '⏸️',
  'look': '👀',
  'gleda': '👀',
  'pogled': '👀',
  'hands': '🤲',
  'ruke': '🤲',
  'širi ruke': '🤲',
  'siri ruke': '🤲',
  'roleplay': '🎭',
  'uloga': '🎭',
  'glumi': '🎭',
  'wave': '👋',
  'maše': '👋',
  'mase': '👋',
  'surprised': '😲',
  'iznenađ': '😲',
  'iznenad': '😲',
  'thinking': '🤔',
  'razmišlja': '🤔',
  'razmislja': '🤔',
  'ابتسامة': '🙂',
  'يبتسم': '🙂',
  'ضحك': '😂',
  'غمزة': '😉',
  'يشير': '👉',
  'يمشي': '🚶',
  'خطوة': '🚶',
  'رقص': '💃',
  'همس': '🤫',
  'صراخ': '📢',
  'يصرخ': '📢',
  'بكاء': '😢',
  'حزين': '😢',
  'غاضب': '😠',
  'صوت': '🎙️',
  'وقفة': '⏸️',
  'صمت': '⏸️',
  'ينظر': '👀',
  'نظرة': '👀',
  'تمثيل': '🎭',
  'يلوّح': '👋',
  'متفاجئ': '😲',
  'يفكر': '🤔',
};

/// Best-effort emoji for a stage-direction label. Exact match first, then
/// substring, so "smiles softly" still finds "smile".
String? emojiForDirection(String label) {
  final l = label.toLowerCase().trim();
  final exact = _stageEmoji[l];
  if (exact != null) return exact;
  for (final e in _stageEmoji.entries) {
    if (l.contains(e.key)) return e.value;
  }
  return null;
}

/// Replaces `[label]` with `emoji label` for plain-text display (Stage mode
/// cue cards, which aren't rich text).
String renderStageDirections(String text) {
  return text.replaceAllMapped(bracketTag, (m) {
    final label = m.group(1)!;
    final emoji = emojiForDirection(label);
    return emoji == null ? m.group(0)! : '$emoji ${m.group(0)}';
  });
}
