# notes4jokes — working notes for Claude

Read this first when picking the project back up on any machine. The user
(informal "ti", not "vi", in Serbian) drives this iteratively: implement a
small thing, rebuild, they test on a real device, report back, repeat. Don't
wait idle for feedback if there's obvious cleanup/verification to do in the
meantime (run `flutter analyze`, review code, fix things you find) — but
don't build large unrequested features either.

## Current status (most recent session)

- **2026-11-27: simplified, iOS-like redesign** (the user wants to finish the
  app and found the feature count hard to focus on). Core = writing jokes,
  tags, one-tap freewrite. Home is just search, tag filter, list, and two
  bottom buttons. Shows, Pomodoro and Settings sit under the "..." menu;
  rating/status under the editor's "i"; follow-along/delete under
  its "..."; keyword marking is in the text selection menu. Category UI was
  removed (data and store API kept, search still matches category names). The
  lined-paper look was removed. Awaiting the user's feedback from the phone.
- **Phone calendar** (joke editor "..." menu, `services/phone_calendar.dart`,
  `add_2_calendar`): opens the system event window; one-way, no sync, no link
  stored. Not yet tried on a device.
- **iOS** builds unsigned through `.github/workflows/build-ios.yml` (manual
  run), installed with Sideloadly.
- Home title is "notes4jokes". The "Shows" list became a **calendar of
  events** (`shows_screen.dart`, `widgets/month_calendar.dart`): `Show.date`
  was added, and each event still holds its set list for Stage mode.
- Categories are back as the broad subject (one per joke): predefined set in
  `AppStore.presetCategories` (translated via `preset-*` strings), custom ones
  only through Settings > Categories so they aren't confused with tags (shown
  with `#`). Picked from the editor's bottom bar or "To category" in the text
  selection menu; home has one dropdown button to filter. Old user categories
  were migrated to tags once (`hasPresets` flag).
- **Freewrite and Pomodoro are one screen** (the user didn't want two titles
  over one file). A timer icon (the user disliked a tomato emoji)
  shows the timer bar; there is no Pomodoro menu
  item. The timer is app-wide (`services/pomodoro.dart`) and rings with two
  generated chimes (`assets/sounds/`) on the alarm stream, plus vibration. No
  system notification, so background ringing isn't guaranteed. The
  back-to-work alarm loops until a writing field is tapped or typed in (or a
  timer button is used); the work period counts from that moment. The freewrite
  text has its own prefs key and must never be cleared by app code.
- **Export** (home "..." menu, `services/export.dart`): one readable .txt of
  the freewrite page, jokes and calendar via the share sheet, plus a data line
  after `backupMarker`.
- **Import** (home "..." menu, `services/backup.dart`, `file_picker`): Merge or
  Replace. Reads the data line; older exports are parsed from the readable text,
  so changing that layout or the translated headings breaks reading them. No
  extra iOS plist keys needed (the picker hands over a copy).
- Logo and launcher icon come from the user's art in `image/` (low
  resolution); generated copies are in `assets/images/` and the Android/iOS
  icon folders. In-app guide: `l10n/help.dart` (Settings > "*"), keep it in
  step with behaviour. The user wants to later screen-record a demo walking
  through every feature.
- Demo videos (4 clips) were recorded on 2026-11-27 into
  `D:\All Work\notes4jokes-demo` with a separate demo app
  (`flutter build apk --debug --android-project-arg demo=true`, id suffix
  `.demo`) so real notes aren't touched. Tell the user not to use the phone
  while a script drives it. A second, dark-theme take is in its `dark` subfolder.
- **Arabic** (4th language, after the redesign commit): RTL comes from
  `flutter_localizations` + `L.localeOf` (Serbian must be `sr-Latn`). Writing
  direction follows the text itself (`services/text_tools.dart`, which also
  folds Arabic letters for search and reads Arabic digits). Use directional
  insets/alignments, and `chevronForward`/`chevronBack` from `widgets/ios.dart`.
  Calendar stays Gregorian, Monday first (user's choice). The translation has
  not been checked by a native speaker.
- **Audio recording was removed** at the user's request (UI, packages, mic
  permission). `Recording` stays in the model and the old audio files stay on
  the phone, so nothing is lost if it comes back. Laugh detection and the
  "Live" tab ideas below are dropped along with it.
- v0.1 core (Jokes, Tags, Shows, Stage mode, Languages) — built, tested, works.
- Theme (`lib/theme.dart`): flat iOS-like, **light by default**, dark and
  "match phone" in Settings. Surfaces are neutral; never let the bordo seed
  tint `surface`/`surfaceContainer*` (it read as tiring purple-brown). Bordo
  only on accents. Stage mode and Follow-along are always dark.
- Stage directions (`[smiles]` style bracket tags + emoji), Stage mode timer,
  and Stage mode vibration setting — built and working.
- Categories (theme folders alongside tags) — built and working.
- Follow-along (teleprompter read-through) — built and working.
- Git: `master`, remote `origin` is
  `https://github.com/Git-FilipPerlic/notes4jokes.git`. Commit and push only
  when the user asks.

## Environment gotchas (don't rediscover these)

- **Debug signing keys differ between machines.** Installing over a build from
  another machine fails with `INSTALL_FAILED_UPDATE_INCOMPATIBLE`; uninstalling
  wipes the user's jokes. Never uninstall without asking. Back up first with
  `adb exec-out run-as com.example.notes4jokes tar -cf - shared_prefs app_flutter`,
  restore with `adb exec-in run-as ... tar -xf -` (skip
  `app_flutter/flutter_assets`) before the first launch, and compare checksums.
  Done once on 2026-11-27 (backup in `D:\All Work\notes4jokes-backup-2026-11-27`).
- `adb` is not on PATH: `D:\Android\Sdk\platform-tools\adb.exe` on this machine.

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

1. **Thesaurus/synonyms** — blocked on a data-source decision (offline word
   list vs. online API like Datamuse, English-only). Ask the user again if
   it comes up.
2. Lower priority, not started: writing reminders, EN/RU translator,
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
