import 'dart:math';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../data/store.dart';
import '../l10n/strings.dart';
import '../services/pomodoro.dart';
import '../services/text_tools.dart';

/// Timer controls shown above the freewrite page. No clock on purpose: the
/// point is to write, the alarm tells you when time is up.
class PomodoroBar extends StatelessWidget {
  const PomodoroBar({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([pomodoro, store]),
      builder: (context, _) => Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 8, 4),
        child: Row(
          children: [
            Expanded(
              child: Text(
                L.t('pomodoroCycleCount', {
                  'a': '${pomodoro.completed}',
                  'b': '${store.pomodoroCyclesBeforeLong}',
                }),
                style: const TextStyle(fontSize: 17),
              ),
            ),
            IconButton(
              tooltip: L.t('reset'),
              icon: const Icon(CupertinoIcons.arrow_counterclockwise),
              onPressed: pomodoro.reset,
            ),
            IconButton.filled(
              tooltip: L.t(pomodoro.running ? 'pause' : 'start'),
              icon: Icon(pomodoro.running
                  ? CupertinoIcons.pause_fill
                  : CupertinoIcons.play_fill),
              onPressed: pomodoro.running ? pomodoro.pause : pomodoro.start,
            ),
            IconButton(
              tooltip: L.t('skip'),
              icon: const Icon(CupertinoIcons.forward_end),
              onPressed: pomodoro.skip,
            ),
            IconButton(
              tooltip: L.t('pomodoroSettings'),
              icon: const Icon(CupertinoIcons.gear),
              onPressed: () => _editSettings(context),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editSettings(BuildContext context) async {
    final values = [
      store.pomodoroWorkMin,
      store.pomodoroShortBreakMin,
      store.pomodoroLongBreakMin,
      store.pomodoroCyclesBeforeLong,
    ];
    const labels = [
      'pomodoroWork',
      'pomodoroShortBreak',
      'pomodoroLongBreak',
      'pomodoroCycles',
    ];
    final typed = [for (final v in values) '$v'];

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(L.t('pomodoroSettings')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < labels.length; i++)
                TextFormField(
                  initialValue: typed[i],
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: L.t(labels[i])),
                  onChanged: (v) => typed[i] = v,
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(L.t('cancel'))),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(L.t('save'))),
        ],
      ),
    );
    if (saved != true) return;

    // At least 1 everywhere: zero minutes or cycles makes no sense.
    int read(int i) => max(1, parseNumber(typed[i]) ?? values[i]);
    store.setPomodoroDurations(
      workMin: read(0),
      shortBreakMin: read(1),
      longBreakMin: read(2),
      cyclesBeforeLong: read(3),
    );
    if (!pomodoro.running) pomodoro.reset();
  }
}
