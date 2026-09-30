# notes4jokes

Note-catching and stage app for comedians. Flutter, Serbian / English / Russian.

## Run it (first time)

This folder has the Dart code only. Generate the platform folders once:

```
cd notes4jokes
flutter create . --project-name notes4jokes --platforms=android,ios
flutter pub get
flutter run
```

## What is in v0.1

- **Jokes:** big writing field, mark keywords (select text, tap "Mark keyword"), 1-5 star rating, status (rough / tested / ready), tags, search.
- **Tags:** typing a tag similar to an existing one asks "merge?". Menu > "Merge similar tags" scans all tags.
- **Shows:** playlist-style. A joke can be in several shows. Drag to reorder, progress "47 of 60 min", ready count.
- **Stage mode:** one tile per joke showing only keywords (large). Tap a keyword to open its full sentence in smaller text (or switch to long-press). Neighbouring tiles are dimmed. Tap-to-advance by default; "Auto" scrolls at the joke's estimated length (~140 words/min) and pauses while a sentence is open.
- **Stage directions:** bracketed inline tags typed straight into the joke text, e.g. `[smiles]`, `[deep voice]`, `[korak unazad]`, for movement/look/expression/hand gesture/voice act-out/roleplay. Rendered italic with a matching emoji, both in the joke editor and on Stage mode cue cards (`lib/services/stage_directions.dart`).
- **Show timer:** a live elapsed/target countdown bar under the Stage mode app bar, driven by the show's target minutes.
- **End-of-time vibration:** configurable per show session from Stage mode's app bar (off / 30s / 1 / 2 / 5 min before target, plus one buzz exactly at time-up). Persisted in the store. No-ops silently on platforms without vibration hardware (e.g. Windows desktop) — only Android/iOS actually buzz.
- **Languages:** sr / en / ru (menu). Add strings in `lib/l10n/strings.dart`.
- **Categories:** a theme-folder layer alongside tags — a joke sits in at most one category (e.g. "Social", "Personal"). Filter chips above the jokes list, long-press a chip to delete it. Separate from tags, which stay multi-select labels.
- **Pomodoro:** writing timer (work / short break / long break, configurable durations and cycle count) reached from the timer icon in the app bar, plus an endless autosaving scratchpad underneath — "one notepad, always right where you left off."
- **Follow-along:** teleprompter-style read-through of one joke's full text (not just keywords), auto-scrolling at roughly its estimated speaking pace, with adjustable font size and speed. Opened from the eye icon in the joke editor. Different from Stage mode, which is keyword-only cue cards across a whole show.
- **Recorder:** record/play/delete short audio takes per joke, in a "Snimci" section at the bottom of the joke editor. Files saved to the app's own documents folder (`lib/widgets/recordings_panel.dart`, uses the `record` + `audioplayers` packages). Needs `RECORD_AUDIO` permission (already added to the Android manifest and iOS Info.plist). **Just implemented — not yet confirmed working on a real device**, see Status below.

## Not built yet (planned as separate modules)

Laugh detection/waveform (builds on top of Recorder above), writing reminders, EN/RU translator, text-to-voice, quotes.

## Backlog (decided, not started)

- **Thesaurus/synonyms:** skipped for now (no data source decided). Revisit later — options considered were an offline hand-built word list vs. an online API (e.g. Datamuse, English-only).
- **Live section:** a planned home screen tab bundling Recorder + stored audio recordings + a joke preview area (Follow-along would move there). Not started — Recorder currently lives inside the joke editor instead.
- **Categories:** ideas mentioned wanting subfolders by theme (e.g. "Social", "Personal") — implemented as the Categories feature above. If a *nested* folder hierarchy (folders within folders) turns out to be wanted instead of the current flat single-select layer, that's a bigger follow-up.

## Status / where things stand

See `CLAUDE.md` for the full working log (environment gotchas, decisions, and what to pick up next) — it's read automatically by Claude Code when this project is opened, on any machine.

## Layout

```
lib/
  models/     Joke, Tag, Category, Show, KeywordRange
  data/       AppStore (ChangeNotifier + shared_preferences JSON)
  services/   tag_similarity.dart, stage_directions.dart
  l10n/       strings.dart
  widgets/    keyword_controller.dart (highlighting + offset tracking), lined_paper.dart
  screens/    home, joke_editor, show, stage, pomodoro, follow_along
```

Storage is a simple JSON blob for now. Replace `AppStore` internals with drift/isar when the recorder arrives; the screens only use the store API.
