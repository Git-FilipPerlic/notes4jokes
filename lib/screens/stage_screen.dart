import 'dart:async';

import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../data/store.dart';
import '../l10n/strings.dart';
import '../models/models.dart';
import '../services/buzz.dart';
import '../services/stage_directions.dart';
import '../services/text_tools.dart';

/// Stage mode: one short "cue card" tile per joke. The current tile is large
/// and bright, neighbours are dimmed. Tap (or long-press) a highlighted
/// keyword to open the full sentence in smaller text; auto-scroll pauses while
/// anything is expanded.
class StageScreen extends StatefulWidget {
  final List<Joke> jokes;
  final int targetMinutes;
  const StageScreen(
      {super.key, required this.jokes, required this.targetMinutes});

  @override
  State<StageScreen> createState() => _StageScreenState();
}

class _StageScreenState extends State<StageScreen> {
  late final PageController _pages;
  int _index = 0;
  bool _auto = false; // tap-first: auto-scroll is opt-in
  bool _longPress = false; // expand on tap or on long-press
  double _speed = 1.0;
  Timer? _timer;

  /// Expanded keywords, keyed "jokeIndex:keywordIndex".
  final Set<String> _expanded = {};

  /// Wall-clock time since Stage mode opened, for the show timer.
  Timer? _clock;
  int _elapsedSec = 0;
  bool _warnFired = false;
  bool _endFired = false;

  @override
  void initState() {
    super.initState();
    _pages = PageController(viewportFraction: 0.72);
    WakelockPlus.enable();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _clock?.cancel();
    _pages.dispose();
    WakelockPlus.disable();
    super.dispose();
  }

  void _tick() {
    setState(() => _elapsedSec++);
    final targetSec = widget.targetMinutes * 60;
    if (targetSec <= 0) return;
    final warn = store.vibrateBeforeEndSec;
    if (!_warnFired && warn > 0 && _elapsedSec == targetSec - warn) {
      _warnFired = true;
      buzz(durationMs: 250);
    }
    if (!_endFired && _elapsedSec >= targetSec) {
      _endFired = true;
      buzz(durationMs: 600);
    }
  }

  String _fmt(int totalSeconds) {
    final s = totalSeconds.abs();
    final m = s ~/ 60;
    final r = s % 60;
    final sign = totalSeconds < 0 ? '-' : '';
    return '$sign${m.toString().padLeft(2, '0')}:${r.toString().padLeft(2, '0')}';
  }

  void _goTo(int i) {
    if (i < 0 || i >= widget.jokes.length) return;
    _pages.animateToPage(
      i,
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeInOutCubic, // eased, never jerky
    );
  }

  void _reschedule() {
    _timer?.cancel();
    if (!_auto || _expanded.isNotEmpty) return;
    if (_index >= widget.jokes.length - 1) return;
    final seconds = widget.jokes[_index].estSeconds / _speed;
    _timer = Timer(
      Duration(milliseconds: (seconds * 1000).round()),
      () => _goTo(_index + 1),
    );
  }

  void _toggle(String key) {
    setState(() {
      if (!_expanded.remove(key)) _expanded.add(key);
    });
    _reschedule(); // pauses while expanded, resumes when collapsed
  }

  @override
  Widget build(BuildContext context) {
    final jokes = widget.jokes;
    final targetSec = widget.targetMinutes * 60;
    final timerProgress =
        targetSec == 0 ? 0.0 : (_elapsedSec / targetSec).clamp(0.0, 1.0);
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text('${_index + 1} / ${jokes.length}',
            textDirection: TextDirection.ltr),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(28),
          child: Column(
            children: [
              LinearProgressIndicator(
                value: targetSec == 0 ? null : timerProgress,
                minHeight: 3,
                color: _endFired ? Colors.redAccent : null,
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  targetSec == 0
                      ? _fmt(_elapsedSec)
                      : '${_fmt(_elapsedSec)} / ${_fmt(targetSec)}',
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    fontSize: 12,
                    color: _endFired ? Colors.redAccent : Colors.white70,
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          PopupMenuButton<int>(
            tooltip: L.t('vibrateBefore'),
            icon: Icon(store.vibrateBeforeEndSec > 0
                ? Icons.vibration
                : Icons.phonelink_erase),
            onSelected: (v) => setState(() => store.setVibrateBeforeEndSec(v)),
            itemBuilder: (_) => [
              PopupMenuItem(value: 0, child: Text(L.t('off'))),
              const PopupMenuItem(value: 30, child: Text('30s')),
              PopupMenuItem(value: 60, child: Text('1 ${L.t('min')}')),
              PopupMenuItem(value: 120, child: Text('2 ${L.t('min')}')),
              PopupMenuItem(value: 300, child: Text('5 ${L.t('min')}')),
            ],
          ),
          IconButton(
            tooltip: _longPress ? L.t('longMode') : L.t('tapMode'),
            icon: Icon(_longPress ? Icons.back_hand : Icons.touch_app),
            onPressed: () => setState(() => _longPress = !_longPress),
          ),
          Tooltip(
            message: L.t('auto'),
            child: Switch(
              value: _auto,
              onChanged: (v) {
                setState(() => _auto = v);
                _reschedule();
              },
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: PageView.builder(
              controller: _pages,
              scrollDirection: Axis.vertical,
              itemCount: jokes.length,
              onPageChanged: (i) {
                setState(() {
                  _index = i;
                  _expanded.clear();
                });
                _reschedule();
              },
              itemBuilder: (context, i) => AnimatedBuilder(
                animation: _pages,
                builder: (context, _) {
                  final page =
                      (_pages.hasClients && _pages.position.haveDimensions)
                          ? (_pages.page ?? _index.toDouble())
                          : _index.toDouble();
                  final diff = (page - i).abs().clamp(0.0, 1.0);
                  return Opacity(
                    opacity: 1.0 - 0.75 * diff,
                    child: Transform.scale(
                      scale: 1.0 - 0.12 * diff,
                      child: _tile(i, jokes[i]),
                    ),
                  );
                },
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              child: Row(
                children: [
                  IconButton.filledTonal(
                    iconSize: 32,
                    tooltip: L.t('prev'),
                    icon: const Icon(Icons.keyboard_arrow_up),
                    onPressed: () => _goTo(_index - 1),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(64)),
                      icon: const Icon(Icons.keyboard_arrow_down, size: 32),
                      label: Text(L.t('next'),
                          style: const TextStyle(fontSize: 20)),
                      onPressed: () => _goTo(_index + 1),
                    ),
                  ),
                  const SizedBox(width: 12),
                  if (_auto)
                    PopupMenuButton<double>(
                      icon: Text('${_speed}x'),
                      onSelected: (v) {
                        setState(() => _speed = v);
                        _reschedule();
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 0.75, child: Text('0.75x')),
                        PopupMenuItem(value: 1.0, child: Text('1.0x')),
                        PopupMenuItem(value: 1.25, child: Text('1.25x')),
                        PopupMenuItem(value: 1.5, child: Text('1.5x')),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tile(int i, Joke joke) {
    final scheme = Theme.of(context).colorScheme;
    final keywords = joke.validKeywords;

    // Cue chips: marked keywords, or the first words as a fallback.
    final cues = <MapEntry<String, String>>[]; // key -> (cue) ; sentence below
    final sentences = <String, String>{};
    if (keywords.isEmpty) {
      cues.add(MapEntry('$i:0', joke.fallbackCue));
      sentences['$i:0'] = joke.text.trim();
    } else {
      for (var k = 0; k < keywords.length; k++) {
        cues.add(MapEntry('$i:$k', joke.keywordText(keywords[k])));
        sentences['$i:$k'] = joke.sentenceOf(keywords[k]);
      }
    }

    // Several keywords can share a sentence; show each sentence once.
    final openSentences = <String>[];
    for (final c in cues) {
      if (_expanded.contains(c.key)) {
        final s = sentences[c.key]!;
        if (!openSentences.contains(s)) openSentences.add(s);
      }
    }

    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: scheme.primary.withValues(alpha: 0.35)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 16,
                runSpacing: 8,
                children: [
                  for (final c in cues)
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _longPress ? null : () => _toggle(c.key),
                      onLongPress: _longPress ? () => _toggle(c.key) : null,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 10), // big tap target
                        child: Text(
                          renderStageDirections(c.value),
                          textAlign: TextAlign.center,
                          textDirection: directionOf(c.value),
                          style: TextStyle(
                            fontSize: 44,
                            fontWeight: FontWeight.w800,
                            height: 1.1,
                            color: _expanded.contains(c.key)
                                ? scheme.primary
                                : Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                alignment: Alignment.topCenter,
                child: openSentences.isEmpty
                    ? const SizedBox(width: double.infinity)
                    : Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          renderStageDirections(openSentences.join('\n\n')),
                          textAlign: TextAlign.center,
                          textDirection: directionOf(joke.text),
                          style: const TextStyle(
                              fontSize: 20,
                              height: 1.35,
                              color: Colors.white70),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
