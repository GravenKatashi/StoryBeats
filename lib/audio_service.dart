import 'package:just_audio/just_audio.dart';
import 'dart:html' as html;

class AudioService {
  AudioService._internal();
  static final AudioService instance = AudioService._internal();

  final AudioPlayer player = AudioPlayer();

  int? currentIndex;
  bool isPlaying = false;
  Duration duration = Duration.zero;
  Duration position = Duration.zero;

  /// Plays a local audio file
  Future<void> play(String filePath, int index) async {
    try {
      // For web, create a blob URL from the file
      if (filePath.startsWith('blob:')) {
        // Already a blob URL
        await player.setUrl(filePath);
      } else {
        // Try to use as a path first (for mobile/desktop)
        try {
          await player.setFilePath(filePath);
        } catch (e) {
          print("Could not set as file path: $e");
          // If it fails, try as URL
          await player.setUrl(filePath);
        }
      }
      
      await player.play();
      currentIndex = index;
      isPlaying = true;
      
      // Get duration
      duration = player.duration ?? Duration.zero;
    } catch (e) {
      print("Error playing file: $e");
    }
  }

  Future<void> pause() async {
    await player.pause();
    isPlaying = false;
  }

  Future<void> resume() async {
    await player.play();
    isPlaying = true;
  }

  Future<void> seek(Duration duration) async {
    await player.seek(duration);
  }

  Future<void> forward(Duration duration) async {
    final newPosition = position + duration;
    if (newPosition < (player.duration ?? Duration.zero)) {
      await player.seek(newPosition);
    }
  }

  Future<void> backward(Duration duration) async {
    final newPosition = position - duration;
    if (newPosition.isNegative) {
      await player.seek(Duration.zero);
    } else {
      await player.seek(newPosition);
    }
  }

  Stream<Duration> getPositionStream() {
    return player.positionStream;
  }

  Stream<Duration?> getDurationStream() {
    return player.durationStream;
  }

  Stream<PlayerState> getPlayerStateStream() {
    return player.playerStateStream;
  }

  Future<void> stop() async {
    await player.stop();
    isPlaying = false;
    position = Duration.zero;
  }
}