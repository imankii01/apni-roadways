import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';

/// The bus horn, on its own player so it sounds *over* the music instead of
/// interrupting it.
class Horn {
  final _player = AudioPlayer();
  bool _loaded = false;

  Future<void> _ensureLoaded() async {
    if (_loaded) return;
    await _player.setAsset('assets/audio/horn.mp3');
    _loaded = true;
  }

  /// Honks. Restarts from the beginning if pressed again mid-honk, the way a
  /// real horn button behaves.
  Future<void> honk() async {
    await _ensureLoaded();
    HapticFeedback.mediumImpact();
    await _player.seek(Duration.zero);
    await _player.play();
  }

  Future<void> dispose() => _player.dispose();
}
