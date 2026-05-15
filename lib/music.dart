import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'audio_service.dart';
import 'music_player_page.dart';
import 'music_fs_stub.dart' if (dart.library.io) 'music_fs_io.dart' as music_fs;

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
  static const _prefsKeyJson = 'local_songs_json';

  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  late SharedPreferences prefs;

  List<Map<String, String>> songs = [];
  bool isLoading = true;

  Map<String, String> _normalizeSongMap(Map<String, dynamic> raw) {
    return {
      'title': raw['title']?.toString() ?? 'Unknown',
      'artist': raw['artist']?.toString() ?? 'Unknown',
      'url': raw['url']?.toString() ?? '',
      'isLocal': raw['isLocal']?.toString() ?? 'true',
      'fileName': raw['fileName']?.toString() ?? '',
      'firestoreDocId': raw['firestoreDocId']?.toString() ?? '',
    };
  }

  void deleteSong(int index) async {
    final songToDelete = songs[index];
    final path = songToDelete['url'];
    if (path != null && path.isNotEmpty) {
      await music_fs.deleteLocalSongFile(path);
    }
    final docId = songToDelete['firestoreDocId'];
    if (docId != null && docId.isNotEmpty) {
      try {
        await firestore.collection('music_tracks').doc(docId).delete();
      } catch (e) {
        debugPrint('Error deleting Firestore metadata: $e');
      }
    }
    setState(() {
      songs.removeAt(index);
    });
    await _saveSongsLocally();
  }

  /// Add music from device storage; file bytes are copied into app-private storage.
  Future<void> addMusicFromFile() async {
    if (kIsWeb) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Adding local music files is supported on mobile and desktop, not in the browser.',
            ),
          ),
        );
      }
      return;
    }

    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['mp3', 'wav', 'aac', 'm4a', 'ogg'],
        allowMultiple: false,
        withReadStream: true,
      );

      if (result == null || result.files.isEmpty) return;

      final file = result.files.first;
      final fileName = file.name;
      final title = fileName.contains('.')
          ? fileName.substring(0, fileName.lastIndexOf('.'))
          : fileName;

      final savedPath = await music_fs.copyPickedSongToAppLibrary(file);
      if (savedPath == null || savedPath.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Could not read that file. Try another folder or file, or grant storage permission.',
              ),
            ),
          );
        }
        return;
      }

      String firestoreDocId = '';
      try {
        final doc = await firestore.collection('music_tracks').add({
          'title': title,
          'artist': 'Local File',
          'file_name': fileName,
          'added_at': FieldValue.serverTimestamp(),
        });
        firestoreDocId = doc.id;
      } catch (e) {
        debugPrint('Error saving metadata to Firestore: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Saved locally, but Firestore metadata failed: $e',
              ),
            ),
          );
        }
      }

      final newSong = <String, String>{
        'title': title,
        'artist': 'Local File',
        'url': savedPath,
        'isLocal': 'true',
        'fileName': fileName,
        'firestoreDocId': firestoreDocId,
      };

      setState(() {
        songs.add(newSong);
      });

      await _saveSongsLocally();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Added: $title')),
        );
      }
    } catch (e, st) {
      debugPrint('addMusicFromFile: $e\n$st');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not add music: $e')),
        );
      }
    }
  }

  Future<void> _saveSongsLocally() async {
    prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(songs);
    await prefs.setString(_prefsKeyJson, encoded);
  }

  Future<void> _loadSongsLocally() async {
    prefs = await SharedPreferences.getInstance();

    List<Map<String, String>> loaded = [];

    final jsonStr = prefs.getString(_prefsKeyJson);
    if (jsonStr != null && jsonStr.isNotEmpty) {
      try {
        final decoded = jsonDecode(jsonStr) as List<dynamic>;
        loaded = decoded
            .map((e) => _normalizeSongMap(e as Map<String, dynamic>))
            .where((s) => s['title']!.isNotEmpty)
            .toList();
      } catch (e) {
        debugPrint('Error parsing local_songs_json: $e');
      }
    }

    if (loaded.isEmpty) {
      final legacy = prefs.getStringList('local_songs') ?? [];
      loaded = legacy
          .where((songStr) {
            final parts = songStr.split('|');
            return parts.isNotEmpty && parts[0].isNotEmpty;
          })
          .map((songStr) {
            final parts = songStr.split('|');
            return _normalizeSongMap({
              'title': parts.isNotEmpty ? parts[0] : 'Unknown',
              'artist': parts.length > 1 ? parts[1] : 'Unknown',
              'url': parts.length > 2 ? parts[2] : '',
              'isLocal': parts.length > 3 ? parts[3] : 'true',
              'fileName': parts.length > 4 ? parts[4] : '',
            });
          })
          .toList();

      if (loaded.isNotEmpty) {
        await prefs.setString(_prefsKeyJson, jsonEncode(loaded));
      }
    }

    setState(() {
      songs = loaded;
      isLoading = false;
    });
  }

  /// Save song play history to Firebase (name and timestamp only)
  Future<void> _saveSongToHistory(String songTitle) async {
    try {
      await firestore.collection('music_history').add({
        'song_name': songTitle,
        'played_at': Timestamp.now(),
      });
    } catch (e) {
      debugPrint('Error saving to Firebase: $e');
    }
  }

  /// Navigate to player page and play song
  Future<void> _playSong(int index) async {
    final song = songs[index];
    final filePath = song['url']!;

    await _saveSongToHistory(song['title']!);

    await AudioService.instance.play(filePath, index);

    if (mounted) {
      Navigator.push(
        context,
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) =>
              MusicPlayerPage(
                title: song['title']!,
                artist: song['artist'] ?? 'Unknown',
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
            'Music Library',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),

          const SizedBox(height: 12),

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
                  kIsWeb ? 'Local files (use app on device)' : 'Add from device',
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
                      kIsWeb
                          ? 'Open StoryBeats on Android, iOS, Windows, or macOS to add music from your folders.'
                          : 'No songs yet. Tap above to pick an audio file from your device — it will be copied into app storage.',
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
                          song['title'] ?? '',
                          style: TextStyle(color: textColor),
                        ),
                        subtitle: Text(
                          song['artist'] ?? '',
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
