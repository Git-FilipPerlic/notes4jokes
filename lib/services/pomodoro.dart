import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../data/store.dart';
import 'buzz.dart';

enum PomodoroPhase { work, shortBreak, longBreak }

/// The writing timer. App-wide, so it keeps running while you move between
/// screens. It counts against the wall clock, so a delayed tick can't make a
/// period longer.
class Pomodoro extends ChangeNotifier {
  Pomodoro({
    DateTime Function()? now,
    void Function(PomodoroPhase)? ring,
    void Function()? silence,
  })  : _now = now ?? DateTime.now,
        _ring = ring ?? _soundAndBuzz,
        _silence = silence ?? _stopSound;

  final DateTime Function() _now;

  /// Called with the phase that is starting.
  final void Function(PomodoroPhase) _ring;
  final void Function() _silence;

  /// True while the "back to work" alarm is sounding.
  bool _ringing = false;
  bool get ringing => _ringing;

  PomodoroPhase _phase = PomodoroPhase.work;
  int _completed = 0;
  DateTime? _endsAt; // set while running
  Duration? _left; // set while paused part-way through a phase
  Timer? _timer;

  PomodoroPhase get phase => _phase;
  int get completed => _completed;
  bool get running => _endsAt != null;

  Duration get _length => Duration(
        minutes: switch (_phase) {
          PomodoroPhase.work => store.pomodoroWorkMin,
          PomodoroPhase.shortBreak => store.pomodoroShortBreakMin,
          PomodoroPhase.longBreak => store.pomodoroLongBreakMin,
        },
      );

  void start() {
    if (running) return;
    _endsAt = _now().add(_left ?? _length);
    _left = null;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
    _keepScreenOn(true);
    notifyListeners();
  }

  /// The writer is back (touched a page or typed): stop the alarm, and count
  /// the work period from this moment.
  void dismiss() {
    if (!_ringing) return;
    _quiet();
    if (running) _endsAt = _now().add(_length);
    notifyListeners();
  }

  void pause() {
    dismiss();
    if (!running) return;
    _left = _endsAt!.difference(_now());
    _stop();
    notifyListeners();
  }

  /// Back to the start of the current phase.
  void reset() {
    _quiet();
    _left = null;
    _stop();
    notifyListeners();
  }

  /// Move on without ringing; keeps running if it was.
  void skip() {
    _quiet();
    _advance();
    notifyListeners();
  }

  @visibleForTesting
  void tick() {
    if (!running || _now().isBefore(_endsAt!)) return;
    _quiet();
    _advance();
    _ringing = _phase == PomodoroPhase.work;
    _ring(_phase);
    notifyListeners();
  }

  void _quiet() {
    if (!_ringing) return;
    _ringing = false;
    _silence();
  }

  void _advance() {
    if (_phase == PomodoroPhase.work) {
      _completed++;
      _phase = _completed % store.pomodoroCyclesBeforeLong == 0
          ? PomodoroPhase.longBreak
          : PomodoroPhase.shortBreak;
    } else {
      _phase = PomodoroPhase.work;
    }
    _left = null;
    if (running) _endsAt = _now().add(_length);
  }

  void _stop() {
    _timer?.cancel();
    _endsAt = null;
    _keepScreenOn(false);
  }

  static Future<void> _keepScreenOn(bool on) async {
    try {
      await WakelockPlus.toggle(enable: on);
    } catch (_) {
      // Not available on this platform.
    }
  }

  static AudioPlayer? _player;
  static Timer? _buzzer;

  /// Changes whenever the sound is stopped or replaced, so a slow start can
  /// tell it is no longer wanted.
  static int _soundId = 0;

  /// A falling chime starts a break and plays once. The call back to writing
  /// repeats, with vibration, until it is dismissed.
  static Future<void> _soundAndBuzz(PomodoroPhase starting) async {
    final back = starting == PomodoroPhase.work;
    _stopSound();
    final id = _soundId;
    buzz(durationMs: back ? 800 : 500);
    if (back) {
      _buzzer = Timer.periodic(
          const Duration(milliseconds: 1800), (_) => buzz(durationMs: 800));
    }
    try {
      final player = _player ??= AudioPlayer();
      await player.stop();
      await player.setReleaseMode(back ? ReleaseMode.loop : ReleaseMode.stop);
      if (id != _soundId) return;
      await player.play(
        AssetSource(back ? 'sounds/work.wav' : 'sounds/break.wav'),
        // Alarm volume, so it is heard even with media muted.
        ctx: AudioContext(
          android: const AudioContextAndroid(
            usageType: AndroidUsageType.alarm,
            contentType: AndroidContentType.sonification,
            audioFocus: AndroidAudioFocus.gainTransientMayDuck,
          ),
        ),
      );
      if (id != _soundId) await player.stop();
    } catch (_) {
      // No audio on this device: the vibration still happens.
    }
  }

  static Future<void> _stopSound() async {
    _soundId++;
    _buzzer?.cancel();
    try {
      await _player?.stop();
    } catch (_) {
      // Nothing was playing.
    }
  }
}

final Pomodoro pomodoro = Pomodoro();
