import 'package:vibration/vibration.dart';

/// A real, noticeable vibration (not the light haptic "click" that
/// HapticFeedback.vibrate() gives, which is too subtle to feel during a
/// performance and easy to miss). No-ops quietly on platforms/devices
/// without a vibration motor (e.g. Windows desktop).
Future<void> buzz({int durationMs = 400}) async {
  try {
    if (await Vibration.hasVibrator()) {
      Vibration.vibrate(duration: durationMs);
    }
  } catch (_) {
    // Unsupported platform: nothing to do.
  }
}
