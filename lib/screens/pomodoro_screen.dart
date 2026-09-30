import 'dart:async';

import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../data/store.dart';
import '../l10n/strings.dart';
import '../services/buzz.dart';
import '../widgets/lined_paper.dart';

enum _Phase { work, shortBreak, longBreak }

/// A simple Pomodoro timer for writing sessions: work / short break / long
/// break, with durations configurable and persisted in the store.
class PomodoroScreen extends StatefulWidget {
  const PomodoroScreen({super.key});

  @override
  State<PomodoroScreen> createState() => _PomodoroScreenState();
}

class _PomodoroScreenState extends State<PomodoroScreen> {
  _Phase _phase = _Phase.work;
  int _remainingSec = 0;
  int _completedWorkSessions = 0;
  bool _running = false;
  Timer? _timer;

  late final TextEditingController _scratchCtrl;
  Timer? _saveDebounce;

  @override
  void initState() {
    super.initState();
    _remainingSec = _phaseDurationSec(_phase);
    _scratchCtrl = TextEditingController(text: store.scratchpad);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _saveDebounce?.cancel();
    store.setScratchpad(_scratchCtrl.text); // flush on the way out
    _scratchCtrl.dispose();
    WakelockPlus.disable();
    super.dispose();
  }

  void _onScratchChanged(String text) {
    _saveDebounce?.cancel();
    _saveDebounce =
        Timer(const Duration(milliseconds: 500), () => store.setScratchpad(text));
  }

  int _phaseDurationSec(_Phase p) {
    switch (p) {
      case _Phase.work:
        return store.pomodoroWorkMin * 60;
      case _Phase.shortBreak:
        return store.pomodoroShortBreakMin * 60;
      case _Phase.longBreak:
        return store.pomodoroLongBreakMin * 60;
    }
  }

  void _start() {
    if (_running) return;
    setState(() => _running = true);
    WakelockPlus.enable();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _pause() {
    _timer?.cancel();
    setState(() => _running = false);
    WakelockPlus.disable();
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _running = false;
      _remainingSec = _phaseDurationSec(_phase);
    });
    WakelockPlus.disable();
  }

  void _tick() {
    if (_remainingSec <= 1) {
      _advancePhase();
      return;
    }
    setState(() => _remainingSec--);
  }

  void _advancePhase() {
    buzz(durationMs: 500);
    setState(() {
      if (_phase == _Phase.work) {
        _completedWorkSessions++;
        final long =
            _completedWorkSessions % store.pomodoroCyclesBeforeLong == 0;
        _phase = long ? _Phase.longBreak : _Phase.shortBreak;
      } else {
        _phase = _Phase.work;
      }
      _remainingSec = _phaseDurationSec(_phase);
    });
  }

  void _skip() {
    final wasRunning = _running;
    _timer?.cancel();
    _advancePhase();
    if (wasRunning) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    }
  }

  String _fmt(int totalSeconds) {
    final m = totalSeconds ~/ 60;
    final s = totalSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  String _phaseLabel(_Phase p) {
    switch (p) {
      case _Phase.work:
        return L.t('pomodoroWork');
      case _Phase.shortBreak:
        return L.t('pomodoroShortBreak');
      case _Phase.longBreak:
        return L.t('pomodoroLongBreak');
    }
  }

  Future<void> _editSettings() async {
    final workCtrl = TextEditingController(text: '${store.pomodoroWorkMin}');
    final shortCtrl =
        TextEditingController(text: '${store.pomodoroShortBreakMin}');
    final longCtrl =
        TextEditingController(text: '${store.pomodoroLongBreakMin}');
    final cyclesCtrl =
        TextEditingController(text: '${store.pomodoroCyclesBeforeLong}');

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(L.t('pomodoroSettings')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: workCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: L.t('pomodoroWork')),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: shortCtrl,
              keyboardType: TextInputType.number,
              decoration:
                  InputDecoration(labelText: L.t('pomodoroShortBreak')),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: longCtrl,
              keyboardType: TextInputType.number,
              decoration:
                  InputDecoration(labelText: L.t('pomodoroLongBreak')),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: cyclesCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: L.t('pomodoroCycles')),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false), child: Text(L.t('no'))),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true), child: Text(L.t('save'))),
        ],
      ),
    );

    if (saved == true) {
      store.setPomodoroDurations(
        workMin: int.tryParse(workCtrl.text) ?? store.pomodoroWorkMin,
        shortBreakMin:
            int.tryParse(shortCtrl.text) ?? store.pomodoroShortBreakMin,
        longBreakMin: int.tryParse(longCtrl.text) ?? store.pomodoroLongBreakMin,
        cyclesBeforeLong:
            int.tryParse(cyclesCtrl.text) ?? store.pomodoroCyclesBeforeLong,
      );
      if (!_running) {
        setState(() => _remainingSec = _phaseDurationSec(_phase));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = _phaseDurationSec(_phase);
    final progress =
        total == 0 ? 0.0 : 1 - (_remainingSec / total).clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(
        title: Text(L.t('pomodoro')),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: L.t('pomodoroSettings'),
            onPressed: _editSettings,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                SizedBox(
                  width: 64,
                  height: 64,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CircularProgressIndicator(value: progress, strokeWidth: 5),
                      Icon(
                        _phase == _Phase.work
                            ? Icons.edit_note
                            : Icons.local_cafe,
                        size: 24,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_phaseLabel(_phase),
                          style: Theme.of(context).textTheme.titleMedium),
                      Text(
                        '${_fmt(_remainingSec)}  ·  ${L.t('pomodoroCycleCount', {
                              'a': '$_completedWorkSessions',
                              'b': '${store.pomodoroCyclesBeforeLong}',
                            })}',
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: L.t('reset'),
                  icon: const Icon(Icons.replay),
                  onPressed: _reset,
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  tooltip: _running ? L.t('pause') : L.t('start'),
                  icon: Icon(_running ? Icons.pause : Icons.play_arrow),
                  onPressed: _running ? _pause : _start,
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: L.t('skip'),
                  icon: const Icon(Icons.skip_next),
                  onPressed: _skip,
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: LinedPaper(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(48, 10, 16, 10),
                  child: TextField(
                    controller: _scratchCtrl,
                    onChanged: _onScratchChanged,
                    maxLines: null,
                    expands: true,
                    textAlignVertical: TextAlignVertical.top,
                    cursorColor: const Color(0xFF7A1631),
                    style: const TextStyle(
                        fontSize: 18, height: 1.4, color: Colors.black87),
                    decoration: InputDecoration(
                      hintText: L.t('scratchpadHint'),
                      hintStyle: const TextStyle(color: Colors.black45),
                      border: InputBorder.none,
                      isCollapsed: true,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
