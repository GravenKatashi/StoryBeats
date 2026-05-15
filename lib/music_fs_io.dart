import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

Future<Directory> _musicLibraryDir() async {
  final base = await getApplicationSupportDirectory();
  final dir = Directory(p.join(base.path, 'music_library'));
  if (!await dir.exists()) {
    await dir.create(recursive: true);
  }
  return dir;
}

String _uniqueStorageName(String originalName) {
  final base = p.basename(originalName).replaceAll(RegExp(r'[^\w\-. ]'), '_');
  final stamp = DateTime.now().millisecondsSinceEpoch;
  return '${stamp}_$base';
}

/// Copies the picked file into app-private storage and returns the absolute path.
Future<String?> copyPickedSongToAppLibrary(PlatformFile file) async {
  final dir = await _musicLibraryDir();
  final name = _uniqueStorageName(file.name);
  final destPath = p.join(dir.path, name);
  final dest = File(destPath);

  final srcPath = file.path;
  if (srcPath != null && srcPath.isNotEmpty) {
    try {
      await File(srcPath).copy(destPath);
      return destPath;
    } catch (_) {
      if (await dest.exists()) {
        try {
          await dest.delete();
        } catch (_) {}
      }
    }
  }

  final stream = file.readStream;
  if (stream != null) {
    final sink = dest.openWrite();
    try {
      await for (final chunk in stream) {
        sink.add(chunk);
      }
      await sink.flush();
      await sink.close();
    } catch (_) {
      try {
        await sink.close();
      } catch (_) {}
      if (await dest.exists()) {
        try {
          await dest.delete();
        } catch (_) {}
      }
      rethrow;
    }
    return destPath;
  }

  final bytes = file.bytes;
  if (bytes != null) {
    await dest.writeAsBytes(bytes, flush: true);
    return destPath;
  }

  return null;
}

Future<void> deleteLocalSongFile(String absolutePath) async {
  try {
    final f = File(absolutePath);
    if (await f.exists()) {
      await f.delete();
    }
  } catch (_) {}
}
