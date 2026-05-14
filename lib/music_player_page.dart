import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'audio_service.dart';

class MusicPlayerPage extends StatefulWidget {
  final String title;
  final String artist;
  final int currentIndex;
  final List<Map<String, String>> songs;
  final bool isDarkMode;
  final Color textColor;

  const MusicPlayerPage({
    super.key,
    required this.title,
    required this.artist,
    required this.currentIndex,
    required this.songs,
    required this.isDarkMode,
    required this.textColor,
  });

  @override
  State<MusicPlayerPage> createState() => _MusicPlayerPageState();
}

class _MusicPlayerPageState extends State<MusicPlayerPage> {
  late AudioService audioService;
  bool isPlaying = false;

  @override
  void initState() {
    super.initState();
    audioService = AudioService.instance;
    isPlaying = audioService.isPlaying;
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return "$minutes:$seconds";
  }

  Future<void> _skipNext() async {
    if (widget.currentIndex < widget.songs.length - 1) {
      final nextSong = widget.songs[widget.currentIndex + 1];
      final filePath = nextSong["url"]!;
      
      // Navigate to next song
      if (mounted) {
        Navigator.pushReplacement(
          context,
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) =>
                MusicPlayerPage(
              title: nextSong["title"]!,
              artist: nextSong["artist"] ?? "Unknown",
              currentIndex: widget.currentIndex + 1,
              songs: widget.songs,
              isDarkMode: widget.isDarkMode,
              textColor: widget.textColor,
            ),
            transitionDuration: const Duration(milliseconds: 300),
            transitionsBuilder: (context, animation, secondaryAnimation, child) {
              return SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(1, 0),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              );
            },
          ),
        );
      }
      
      await audioService.play(filePath, widget.currentIndex + 1);
      setState(() => isPlaying = true);
    }
  }

  Future<void> _skipPrevious() async {
    if (widget.currentIndex > 0) {
      final prevSong = widget.songs[widget.currentIndex - 1];
      final filePath = prevSong["url"]!;
      
      // Navigate to previous song
      if (mounted) {
        Navigator.pushReplacement(
          context,
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) =>
                MusicPlayerPage(
              title: prevSong["title"]!,
              artist: prevSong["artist"] ?? "Unknown",
              currentIndex: widget.currentIndex - 1,
              songs: widget.songs,
              isDarkMode: widget.isDarkMode,
              textColor: widget.textColor,
            ),
            transitionDuration: const Duration(milliseconds: 300),
            transitionsBuilder: (context, animation, secondaryAnimation, child) {
              return SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(-1, 0),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              );
            },
          ),
        );
      }
      
      await audioService.play(filePath, widget.currentIndex - 1);
      setState(() => isPlaying = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = widget.isDarkMode ? Colors.black : Colors.white;
    final isDarkMode = widget.isDarkMode;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: isDarkMode ? Colors.grey.shade900 : Colors.lightBlue,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text("Now Playing"),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Container(
          height: MediaQuery.of(context).size.height - 100,
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Album Art
              Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: isDarkMode
                      ? Colors.grey.shade800
                      : Colors.blue.shade100,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 10,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Icon(
                  Icons.music_note,
                  size: 120,
                  color: isDarkMode ? Colors.white30 : Colors.blue.shade300,
                ),
              ),

              // Song Info
              Column(
                children: [
                  Text(
                    widget.title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: widget.textColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.artist,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      color: isDarkMode ? Colors.white70 : Colors.grey,
                    ),
                  ),
                ],
              ),

              // Duration Slider
              StreamBuilder<Duration>(
                stream: audioService.getPositionStream(),
                builder: (context, positionSnapshot) {
                  final position = positionSnapshot.data ?? Duration.zero;
                  audioService.position = position;

                  return StreamBuilder<Duration?>(
                    stream: audioService.getDurationStream(),
                    builder: (context, durationSnapshot) {
                      final duration =
                          durationSnapshot.data ?? Duration.zero;
                      audioService.duration = duration;

                      return Column(
                        children: [
                          SliderTheme(
                            data: SliderThemeData(
                              trackHeight: 4,
                              thumbShape: const RoundSliderThumbShape(
                                enabledThumbRadius: 10,
                              ),
                              overlayShape: const RoundSliderOverlayShape(
                                overlayRadius: 16,
                              ),
                            ),
                            child: Slider(
                              value: position.inMilliseconds.toDouble(),
                              max: duration.inMilliseconds.toDouble(),
                              onChanged: (value) {
                                audioService.seek(
                                  Duration(milliseconds: value.toInt()),
                                );
                              },
                              activeColor: Colors.lightBlue,
                              inactiveColor: isDarkMode
                                  ? Colors.grey.shade700
                                  : Colors.grey.shade300,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _formatDuration(position),
                                style: TextStyle(
                                  color: isDarkMode
                                      ? Colors.white70
                                      : Colors.grey,
                                  fontSize: 12,
                                ),
                              ),
                              Text(
                                _formatDuration(duration),
                                style: TextStyle(
                                  color: isDarkMode
                                      ? Colors.white70
                                      : Colors.grey,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  );
                },
              ),

              // Player Controls
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Back Button
                  CircleAvatar(
                    radius: 32,
                    backgroundColor: isDarkMode
                        ? Colors.grey.shade800
                        : Colors.blue.shade100,
                    child: IconButton(
                      icon: const Icon(Icons.skip_previous),
                      iconSize: 32,
                      color: widget.textColor,
                      onPressed: _skipPrevious,
                    ),
                  ),

                  // Play/Pause Button
                  StreamBuilder<PlayerState>(
                    stream: audioService.getPlayerStateStream(),
                    builder: (context, snapshot) {
                      final playerState = snapshot.data;
                      final isPlaying =
                          playerState?.playing ?? false;

                      return CircleAvatar(
                        radius: 40,
                        backgroundColor: Colors.lightBlue,
                        child: IconButton(
                          icon: Icon(
                            isPlaying ? Icons.pause : Icons.play_arrow,
                          ),
                          iconSize: 40,
                          color: Colors.white,
                          onPressed: () async {
                            if (isPlaying) {
                              await audioService.pause();
                            } else {
                              await audioService.resume();
                            }
                            setState(() {});
                          },
                        ),
                      );
                    },
                  ),

                  // Forward Button
                  CircleAvatar(
                    radius: 32,
                    backgroundColor: isDarkMode
                        ? Colors.grey.shade800
                        : Colors.blue.shade100,
                    child: IconButton(
                      icon: const Icon(Icons.skip_next),
                      iconSize: 32,
                      color: widget.textColor,
                      onPressed: _skipNext,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
