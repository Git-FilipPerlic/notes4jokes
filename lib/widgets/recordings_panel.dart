import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../l10n/strings.dart';
import '../models/models.dart';

/// Record and play back short audio takes of a joke. Files live in the app's
/// own documents folder (no storage permission needed); only RECORD_AUDIO is
/// required to record.
class RecordingsPanel extends StatefulWidget {
  final List<Recording> recordings;
  final ValueChanged<List<Recording>> onChanged;
  const RecordingsPanel(
      {super.key, required this.recordings, required this.onChanged});

  @override
  State<RecordingsPanel> createState() => _RecordingsPanelState();
}

class _RecordingsPanelState extends State<RecordingsPanel> {
  final _recorder = AudioRecorder();
  final _player = AudioPlayer();
  bool _recording = false;
  int _elapsedSec = 0;
  Timer? _timer;
  String? _playingId;

  @override
  void initState() {
    super.initState();
    _player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playingId = null);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _recorder.dispose();
    _player.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    if (!await _recorder.hasPermission()) return;
    final dir = await getApplicationDocumentsDirectory();
    final path =
        '${dir.path}/rec_${DateTime.now().microsecondsSinceEpoch}.m4a';
    await _recorder.start(const RecordConfig(), path: path);
    setState(() {
      _recording = true;
      _elapsedSec = 0;
    });
    _timer = Timer.periodic(
        const Duration(seconds: 1), (_) => setState(() => _elapsedSec++));
  }

  Future<void> _stop() async {
    final path = await _recorder.stop();
    _timer?.cancel();
    final seconds = _elapsedSec;
    setState(() => _recording = false);
    if (path != null) {
      final rec = Recording(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        path: path,
        created: DateTime.now(),
        durationMs: seconds * 1000,
      );
      widget.onChanged([...widget.recordings, rec]);
    }
  }

  Future<void> _togglePlay(Recording r) async {
    if (_playingId == r.id) {
      await _player.stop();
      setState(() => _playingId = null);
    } else {
      await _player.stop();
      setState(() => _playingId = r.id);
      await _player.play(DeviceFileSource(r.path));
    }
  }

  void _delete(Recording r) {
    File(r.path).delete().catchError((_) => File(r.path));
    widget.onChanged(widget.recordings.where((x) => x.id != r.id).toList());
  }

  String _fmt(int totalSeconds) {
    final m = totalSeconds ~/ 60;
    final s = totalSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FilledButton.tonalIcon(
          icon: Icon(_recording ? Icons.stop : Icons.mic),
          label: Text(_recording ? _fmt(_elapsedSec) : L.t('record')),
          onPressed: _recording ? _stop : _start,
        ),
        const SizedBox(height: 8),
        for (final r in widget.recordings)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: IconButton(
              icon: Icon(_playingId == r.id
                  ? Icons.stop_circle
                  : Icons.play_circle_outline),
              onPressed: () => _togglePlay(r),
            ),
            title: Text(_fmt((r.durationMs / 1000).round())),
            subtitle: Text(
                '${r.created.hour.toString().padLeft(2, '0')}:${r.created.minute.toString().padLeft(2, '0')}'),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _delete(r),
            ),
          ),
      ],
    );
  }
}
