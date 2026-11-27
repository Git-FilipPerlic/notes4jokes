import 'dart:async';

import 'package:flutter/material.dart';

import '../data/store.dart';
import '../l10n/strings.dart';
import '../models/models.dart';
import '../services/stage_directions.dart';
import '../services/text_tools.dart';

/// Teleprompter-style read-through: the joke's full text, auto-scrolling at
/// roughly its estimated speaking pace, with an adjustable font size for
/// whoever's reading it. Unlike Stage mode (keywords only, multi-joke), this
/// shows one joke's whole text — for reading it through before it's memorized.
class FollowAlongScreen extends StatefulWidget {
  final Joke joke;
  const FollowAlongScreen({super.key, required this.joke});

  @override
  State<FollowAlongScreen> createState() => _FollowAlongScreenState();
}

class _FollowAlongScreenState extends State<FollowAlongScreen> {
  final _scroll = ScrollController();
  Timer? _timer;
  bool _playing = false;
  double _speed = 1.0;
  late double _fontSize;

  @override
  void initState() {
    super.initState();
    _fontSize = store.followAlongFontSize;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  void _play() {
    if (_playing) return;
    setState(() => _playing = true);
    const tick = Duration(milliseconds: 30);
    final totalMs = widget.joke.estSeconds * 1000 / _speed;
    final ticks = totalMs / tick.inMilliseconds;
    _timer = Timer.periodic(tick, (_) {
      if (!_scroll.hasClients) return;
      final maxExtent = _scroll.position.maxScrollExtent;
      if (maxExtent <= 0) return;
      final next = _scroll.offset + maxExtent / ticks;
      if (next >= maxExtent) {
        _scroll.jumpTo(maxExtent);
        _pause();
      } else {
        _scroll.jumpTo(next);
      }
    });
  }

  void _pause() {
    _timer?.cancel();
    if (mounted) setState(() => _playing = false);
  }

  void _changeFont(double delta) {
    setState(() => _fontSize = (_fontSize + delta).clamp(16, 64));
    store.setFollowAlongFontSize(_fontSize);
  }

  @override
  Widget build(BuildContext context) {
    final text = renderStageDirections(widget.joke.text.trim());
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text(L.t('followAlong')),
        actions: [
          IconButton(
            icon: const Icon(Icons.text_decrease),
            tooltip: L.t('smaller'),
            onPressed: () => _changeFont(-2),
          ),
          IconButton(
            icon: const Icon(Icons.text_increase),
            tooltip: L.t('bigger'),
            onPressed: () => _changeFont(2),
          ),
          PopupMenuButton<double>(
            icon: Text('${_speed}x'),
            onSelected: (v) => setState(() => _speed = v),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 0.75, child: Text('0.75x')),
              PopupMenuItem(value: 1.0, child: Text('1.0x')),
              PopupMenuItem(value: 1.25, child: Text('1.25x')),
              PopupMenuItem(value: 1.5, child: Text('1.5x')),
            ],
          ),
        ],
      ),
      body: SingleChildScrollView(
        controller: _scroll,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: SizedBox(
          width: double.infinity,
          child: Text(
            text,
            textDirection: directionOf(widget.joke.text),
            style: TextStyle(
              fontSize: _fontSize,
              height: 1.5,
              letterSpacing: 0,
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        icon: Icon(_playing ? Icons.pause : Icons.play_arrow),
        label: Text(_playing ? L.t('pause') : L.t('start')),
        onPressed: _playing ? _pause : _play,
      ),
    );
  }
}
