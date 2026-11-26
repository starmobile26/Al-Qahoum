import 'package:audioplayers/audioplayers.dart';

class SoundService {
  SoundService._();
  static final SoundService instance = SoundService._();

  final AudioPlayer _player = AudioPlayer();

  Future<void> playNoSulfa() async {
    try {
      await _player.stop();
      await _player.play(AssetSource('audio/nosulfa.mp3'));
    } catch (_) {
      try {
        await _player.play(AssetSource('ph/nosulfa.mp3'));
      } catch (_) {}
    }
  }

  Future<void> playSulfa() async {
    try {
      await _player.stop();
      await _player.play(AssetSource('audio/sulfa.mp3'));
    } catch (_) {
      try {
        await _player.play(AssetSource('ph/sulfa.mp3'));
      } catch (_) {}
    }
  }

  Future<void> playSuccess() async {
    try {
      await _player.stop();
      await _player.play(AssetSource('audio/sdad.mp3'));
    } catch (_) {
      try {
        await _player.play(AssetSource('ph/sdad.mp3'));
      } catch (_) {}
    }
  }
}
