import 'package:flutter/material.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import 'audio_service.dart';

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

  List<Map<String, String>> songs = [];

  void deleteSong(int index) {
    setState(() {
      songs.removeAt(index);
    });
  }

  /// Add music from local file
  Future<void> addMusicFromFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['mp3', 'wav', 'aac', 'm4a', 'ogg'],
    );
    if (result != null && result.files.single.path != null) {
      final filePath = result.files.single.path!;
      final fileName = filePath.split(Platform.pathSeparator).last;
      final title = fileName.split('.').first;
      setState(() {
        songs.add({
          "title": title,
          "artist": "Local File",
          "url": filePath,
          "isLocal": "true",
        });
      });
    }
  }

  @override
  void initState() {
    super.initState();
    loadSongs();
  }

  Future<void> loadSongs() async {
    final snapshot = await firestore.collection("songs").get();

    final loadedSongs = snapshot.docs.map((doc) {
      final data = doc.data();
      return {
        "title": data["title"] as String,
        "artist": data["artist"] as String,
        "url": data["url"] as String,
      };
    }).toList();

    setState(() {
      songs = loadedSongs;
    });
  }

  /// Extract simple title from URL
  String extractTitleFromUrl(String url) {
    try {
      final uri = Uri.parse(url);
      final file = uri.pathSegments.isNotEmpty
          ? uri.pathSegments.last
          : "Unknown Song";

      return file.split('.').first;
    } catch (e) {
      return "Unknown Song";
    }
  }

  Future<void> playSong(int index) async {
    final song = songs[index];
    final filePath = song["url"];
    if (filePath == null) return;
    await AudioService.instance.play(filePath, index);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = widget.isDarkMode;
    final textColor = widget.textColor;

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
            child: ListView.builder(
              itemCount: songs.length,
              itemBuilder: (context, index) {
                final song = songs[index];

                return ListTile(
                  onTap: () => playSong(index),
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
