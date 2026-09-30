# notes4jokes — working notes for Claude

Read this first when picking the project back up on any machine. The user
(informal "ti", not "vi", in Serbian) drives this iteratively: implement a
small thing, rebuild, they test on a real device, report back, repeat. Don't
wait idle for feedback if there's obvious cleanup/verification to do in the
meantime (run `flutter analyze`, review code, fix things you find) — but
don't build large unrequested features either.

## Current status (most recent session)

- v0.1 core (Jokes, Tags, Shows, Stage mode, Languages) — built, tested, works.
- Theme: everything seeded from a bordo (`#7A1631`) color, but **surfaces are
  overridden to neutral dark gray** (`main.dart`, `ColorScheme.fromSeed(...).copyWith(surface: ...)`).
  Do NOT let bordo (or any single seed hue) drive `surface`/`surfaceContainer*`
  again — an earlier attempt made the whole dark theme read as tiring
  purple-brown. Bordo should only show up on accents (AppBar, buttons, chips).
- Stage directions (`[smiles]` style bracket tags + emoji), Stage mode timer,
  and Stage mode vibration setting — built and working.
- Pomodoro + endless autosaving scratchpad — built and working.
- Categories (theme folders alongside tags) — built and working.
- Follow-along (teleprompter read-through) — built and working.
- Recorder (record/play/delete audio takes per joke, in the joke editor's
  "Snimci" section) — **just implemented this session, not yet confirmed
  working on the phone.** Next step when resuming: get the user to actually
  record + play back a take and confirm, then fix whatever's wrong.
- Git repo initialized locally (`master` branch). No remote configured yet —
  `gh` CLI isn't installed/authenticated on the dev machine. If the user wants
  this pushed to GitHub, either install+auth `gh` or ask them for a remote
  URL to `git remote add origin <url>` and push.

## Environment gotchas (don't rediscover these)

- **Dev machine is Windows**, project lives on the `D:` drive, but the Gradle
  and pub caches are on `C:`. Kotlin's incremental compiler crashes trying to
  relativize paths across drive letters (`this and base files have different
  roots`). Fixed by `kotlin.incremental=false` in `android/gradle.properties`
  — don't remove that.
- Android SDK cmdline-tools were missing initially; installed manually to
  `%LOCALAPPDATA%\Android\sdk\cmdline-tools\latest` and licenses accepted via
  `flutter doctor --android-licenses`.
- `android/app/build.gradle.kts`: `compileSdk` and `targetSdk` are hardcoded
  to `36` (not `flutter.compileSdkVersion`, which resolved to a stale 33 and
  broke the `vibration` package's androidx deps, which need >=34).
- The `vibration` package: pin to `^3.2.1`+ (the `2.x` line hardcodes
  `compileSdkVersion 33` in its own Android build.gradle and won't compile
  against a newer app compileSdk).
- The `record` package: pin to `^6.0.0`+. A `^5.1.2` resolution pulled in a
  `record_linux` version that doesn't implement the abstract methods on the
  `record_platform_interface` version pub picked alongside it (compile error
  about `startStream`/`hasPermission`) — this only surfaces at Dart kernel
  compile time, even though the target is Android, because the whole plugin
  federation gets analyzed.
- `HapticFeedback.vibrate()` (from `flutter/services.dart`) is too subtle to
  feel reliably (it's a UI "click", not a real buzz) — real vibration goes
  through `lib/services/buzz.dart`, which uses the `vibration` package's
  actual Vibrator API. Use `buzz()` for anything the user needs to *feel*,
  not `HapticFeedback`.
- Phone used for testing: Samsung Galaxy A34 (SM-A346B), connected via USB,
  `adb devices` needs the on-phone "Allow USB debugging" prompt confirmed
  after every fresh pairing.
- AppBar actions must stay icon-only / compact in `stage_screen.dart` —
  text-labeled buttons (e.g. a `TextButton` with "Dugi dodir"/"Dodir") looked
  fine on the wide Windows desktop test window but overflowed and became
  inaccessible on an actual phone-width screen. Always sanity-check AppBar
  action rows against a narrow width, not just the desktop window.
- No Chrome installed on the dev machine (only Edge) and no Android emulator
  set up (cmdline-tools were missing) — that's why testing happened on
  Windows desktop first, then a real phone once the SDK was fixed. An
  Android emulator still isn't set up; real-phone-over-USB is the only
  Android test path right now.

## Next steps / ideas not yet started

In the order the user cared about them:

1. **Confirm Recorder works** on the phone (record → stop → play → delete).
   Fix anything broken.
2. **Thesaurus/synonyms** — blocked on a data-source decision (offline word
   list vs. online API like Datamuse, English-only). Ask the user again if
   it comes up.
3. **Live section** — a possible future home screen tab bundling Recorder +
   stored recordings + a joke preview (Follow-along). Not committed to; the
   user deferred it in favor of building Recorder into the existing joke
   editor first. Revisit only if asked.
4. **Laugh detection / waveform** — builds on top of Recorder, not started.
5. Lower priority, not started: writing reminders, EN/RU translator,
   text-to-voice, quotes module.

## Conventions established in this codebase

- Plain `ChangeNotifier` + JSON blob in `shared_preferences` via
  `lib/data/store.dart` (`AppStore`, singleton `store`). No code generation.
  New persisted fields: add a private field + getter, load in `load()`,
  serialize in `_save()`, and a setter that calls `_changed()` (or just
  `_save()` directly if nothing needs to react live — see `setScratchpad`,
  which skips `notifyListeners()` on purpose since the whole `MaterialApp` is
  wrapped in a `ListenableBuilder` on `store` and doesn't need a rebuild per
  keystroke).
- `lib/l10n/strings.dart`: flat `Map<String, Map<String, String>>` for
  `sr`/`en`/`ru`. Every new UI string needs an entry in all three languages,
  kept in the same order across the three maps.
- Everything localized via `L.t('key', {...args})`; args use `{a}`/`{b}`
  placeholders.
- Rebuild/relaunch loop for Windows desktop: kill `notes4jokes.exe` first
  (`Get-Process notes4jokes | Stop-Process -Force` via the PowerShell tool —
  the Bash tool's `$_` gets mangled by the shell before reaching PowerShell,
  so use the PowerShell tool for that specific command), then
  `flutter run -d windows` again in the background. For the phone, target
  device id directly (`flutter run -d RZCW92Q0BXX` for this Samsung A34, or
  whatever `flutter devices` reports).
