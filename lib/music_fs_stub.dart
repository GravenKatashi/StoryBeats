import 'package:file_picker/file_picker.dart';

/// Web / non-IO platforms: local file copy is not supported.
Future<String?> copyPickedSongToAppLibrary(PlatformFile file) async => null;

Future<void> deleteLocalSongFile(String absolutePath) async {}
