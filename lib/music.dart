import 'package:flutter/material.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import 'audio_service.dart';
import 'music_player_page.dart';

class MusicPage extends StatefulWidget {
  final bool isDarkMode;
  final Color textColor;

  const MusicPage({
    super.key,
    required this.isDarkMode,
    required this.textColor,
  });

  @override
  State<MusicPage> createState() => _MusicPageState();
}

class _MusicPageState extends State<MusicPage> {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  late SharedPreferences prefs;

  List<Map<String, String>> songs = [];
  bool isLoading = true;

  void deleteSong(int index) async {
    final songToDelete = songs[index];
    setState(() {
      songs.removeAt(index);
    });
    
    // Update local storage
    await _saveSongsLocally();
  }

  /// Add music from local file and save to local storage
  Future<void> addMusicFromFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['mp3', 'wav', 'aac', 'm4a', 'ogg'],
    );
    if (result != null && result.files.isNotEmpty) {
      final file = result.files.first;
      
      // Extract filename
      String fileName = file.name;
      String title = fileName.split('.').first;
      
      // For web, use the file name; for mobile, use the path
      String fileIdentifier = (file.path != null && file.path!.isNotEmpty) 
          ? file.path! 
          : file.name;
      
      final newSong = {
        "title": title,
        "artist": "Local File",
        "url": fileIdentifier,
        "isLocal": "true",
        "fileName": fileName,
      };
      
      setState(() {
        songs.add(newSong);
      });
      
      // Save to local storage
      await _saveSongsLocally();
      
      // Show success message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Added: $title")),
        );
      }
      
      print("Added song: $title - $fileIdentifier");
    }
  }

  /// Save songs list to local storage
  Future<void> _saveSongsLocally() async {
    prefs = await SharedPreferences.getInstance();
    
    // Convert songs list to JSON strings
    final songsList = songs.map((song) {
      return '${song["title"]}|${song["artist"]}|${song["url"]}|${song["isLocal"]}|${song["fileName"] ?? ""}';
    }).toList();
    
    await prefs.setStringList('local_songs', songsList);
    print("Saved ${songsList.length} songs to local storage");
    for (var song in songsList) {
      print("  - $song");
    }
  }

  /// Load songs from local storage
  Future<void> _loadSongsLocally() async {
    prefs = await SharedPreferences.getInstance();
    
    final localSongs = prefs.getStringList('local_songs') ?? [];
    print("Loaded ${localSongs.length} songs from local storage");
    
    setState(() {
      songs = localSongs.where((songStr) {
        final parts = songStr.split('|');
        return parts.isNotEmpty && parts[0].isNotEmpty;
      }).map((songStr) {
        final parts = songStr.split('|');
        return {
          "title": parts.length > 0 ? parts[0] : "Unknown",
          "artist": parts.length > 1 ? parts[1] : "Unknown",
          "url": parts.length > 2 ? parts[2] : "",
          "isLocal": parts.length > 3 ? parts[3] : "true",
          "fileName": parts.length > 4 ? parts[4] : "",
        };
      }).toList();
      isLoading = false;
    });
    
    print("Parsed songs: ${songs.length}");
    for (var song in songs) {
      print("  - ${song["title"]} (${song["url"]})");
    }
  }

  /// Save song play history to Firebase (name and timestamp only)
  Future<void> _saveSongToHistory(String songTitle) async {
    try {
      await firestore.collection("music_history").add({
        "song_name": songTitle,
        "played_at": Timestamp.now(),
      });
    } catch (e) {
      print("Error saving to Firebase: $e");
    }
  }

  /// Navigate to player page and play song
  Future<void> _playSong(int index) async {
    final song = songs[index];
    final filePath = song["url"]!;
    
    // Save to Firebase history
    await _saveSongToHistory(song["title"]!);
    
    // Play the song
    await AudioService.instance.play(filePath, index);
    
    // Navigate to player page
    if (mounted) {
      Navigator.push(
        context,
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) =>
              MusicPlayerPage(
            title: song["title"]!,
            artist: song["artist"] ?? "Unknown",
            currentIndex: index,
            songs: songs,
            isDarkMode: widget.isDarkMode,
            textColor: widget.textColor,
          ),
          transitionDuration: const Duration(milliseconds: 300),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final tween = Tween(begin: const Offset(0, 1), end: Offset.zero);
            return SlideTransition(
              position: animation.drive(tween),
              child: child,
            );
          },
        ),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _loadSongsLocally();
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = widget.isDarkMode;
    final textColor = widget.textColor;

    if (isLoading) {
      return Center(
        child: CircularProgressIndicator(
          color: isDarkMode ? Colors.white : Colors.black,
        ),
      );
    }

    return Container(
      color: isDarkMode ? Colors.black : Colors.transparent,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Music Library",
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),

          const SizedBox(height: 12),

          /// DOTTED UPLOAD BUTTON (Local file only)
          GestureDetector(
            onTap: addMusicFromFile,
            child: DottedBorder(
              borderType: BorderType.RRect,
              radius: const Radius.circular(12),
              dashPattern: const [6, 4],
              color: Colors.grey,
              child: Container(
                height: 110,
                width: double.infinity,
                alignment: Alignment.center,
                child: Text(
                  "Add Local File",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 16),
          Divider(color: isDarkMode ? Colors.white24 : Colors.grey),
          const SizedBox(height: 16),

          Expanded(
            child: songs.isEmpty
                ? Center(
                    child: Text(
                      "No songs added yet. Tap 'Add Local File' to get started!",
                      style: TextStyle(
                        color: isDarkMode ? Colors.white70 : Colors.grey,
                        fontSize: 14,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  )
                : ListView.builder(
                    itemCount: songs.length,
                    itemBuilder: (context, index) {
                      final song = songs[index];

                      return ListTile(
                        onTap: () => _playSong(index),
                        leading: Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            color: isDarkMode
                                ? Colors.grey.shade800
                                : Colors.blue.shade100,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.music_note),
                        ),
                        title: Text(
                          song["title"] ?? "",
                          style: TextStyle(color: textColor),
                        ),
                        subtitle: Text(
                          song["artist"] ?? "",
                          style: TextStyle(
                            color: isDarkMode ? Colors.white70 : Colors.grey,
                          ),
                        ),
                        trailing: PopupMenuButton<String>(
                          icon: Icon(Icons.more_vert, color: textColor),
                          onSelected: (value) {
                            if (value == 'delete') {
                              deleteSong(index);
                            }
                          },
                          itemBuilder: (context) => [
                            const PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete'),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
