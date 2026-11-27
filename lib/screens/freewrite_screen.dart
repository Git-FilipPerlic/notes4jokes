import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../data/store.dart';
import '../l10n/strings.dart';
import '../services/pomodoro.dart';
import '../services/text_tools.dart';
import '../widgets/pomodoro_bar.dart';

/// The one endless page for free association. Always opens where you left
/// off, with the cursor at the end, and saves by itself. Nothing in the app
/// clears it. The timer icon shows the writing timer.
class FreewriteScreen extends StatefulWidget {
  const FreewriteScreen({super.key});

  @override
  State<FreewriteScreen> createState() => _FreewriteScreenState();
}

class _FreewriteScreenState extends State<FreewriteScreen>
    with WidgetsBindingObserver {
  late final TextEditingController _text;
  Timer? _debounce;
  late bool _showTimer = pomodoro.running;

  @override
  void initState() {
    super.initState();
    _text = TextEditingController(text: store.scratchpad)
      ..selection = TextSelection.collapsed(offset: store.scratchpad.length);
    WidgetsBinding.instance.addObserver(this);
  }

  /// The system may kill a backgrounded app, so don't wait for the debounce.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _flush();
  }

  void _flush() {
    _debounce?.cancel();
    store.setScratchpad(_text.text);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _flush();
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surfaceContainer,
      appBar: AppBar(
        backgroundColor: scheme.surfaceContainer,
        title: Text(L.t('freewrite')),
        actions: [
          IconButton(
            tooltip: L.t('pomodoro'),
            isSelected: _showTimer,
            icon: Icon(
                _showTimer ? CupertinoIcons.timer_fill : CupertinoIcons.timer),
            onPressed: () => setState(() => _showTimer = !_showTimer),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (_showTimer) const PomodoroBar(),
            Expanded(
              child: AutoDirection(
                controller: _text,
                builder: (direction) => TextField(
                  textDirection: direction,
                  controller: _text,
                  autofocus: true,
                  expands: true,
                  maxLines: null,
                  textAlignVertical: TextAlignVertical.top,
                  textCapitalization: TextCapitalization.sentences,
                  style: const TextStyle(
                      fontSize: 18, height: 1.5, letterSpacing: 0),
                  onTap: pomodoro.dismiss,
                  onChanged: (_) {
                    pomodoro.dismiss();
                    _debounce?.cancel();
                    _debounce =
                        Timer(const Duration(milliseconds: 500), _flush);
                  },
                  decoration: InputDecoration(
                    hintText: L.t('scratchpadHint'),
                    hintStyle: TextStyle(color: scheme.onSurfaceVariant),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
