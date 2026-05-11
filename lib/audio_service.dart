import 'package:just_audio/just_audio.dart';

class AudioService {
  AudioService._internal();
  static final AudioService instance = AudioService._internal();

  final AudioPlayer player = AudioPlayer();

  int? currentIndex;
  bool isPlaying = false;

  /// Plays a local audio file
  Future<void> play(String filePath, int index) async {
    await player.setFilePath(filePath);
    await player.play();
    currentIndex = index;
    isPlaying = true;
  }

  Future<void> pause() async {
    await player.pause();
    isPlaying = false;
  }

  Future<void> resume() async {
    await player.play();
    isPlaying = true;
  }
}