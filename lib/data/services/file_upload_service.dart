import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

class PickedTranscriptFile {
  const PickedTranscriptFile({
    required this.name,
    required this.extension,
    this.path,
    this.bytes,
  });

  final String name;
  final String extension;
  final String? path;
  final Uint8List? bytes;

  bool get hasReadableContent {
    return (path != null && path!.isNotEmpty) ||
        (bytes != null && bytes!.isNotEmpty);
  }
}

abstract class FileUploadService {
  Future<PickedTranscriptFile?> pickAudioFile();

  Future<PickedTranscriptFile?> pickTextFile();
}

class LocalFileUploadService implements FileUploadService {
  static const List<String> _audioExtensions = <String>[
    'mp3',
    'wav',
    'm4a',
    'aac',
    'ogg',
    'opus',
    'webm',
    'amr',
    'flac',
  ];

  static const List<String> _textExtensions = <String>[
    'txt',
    'text',
    'md',
    'log',
    'json',
    'csv',
  ];

  @override
  Future<PickedTranscriptFile?> pickAudioFile() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: _audioExtensions,
      allowMultiple: false,
      withData: kIsWeb,
    );
    return _mapResult(result);
  }

  @override
  Future<PickedTranscriptFile?> pickTextFile() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: _textExtensions,
      allowMultiple: false,
      withData: kIsWeb,
    );
    return _mapResult(result);
  }

  PickedTranscriptFile? _mapResult(FilePickerResult? result) {
    if (result == null || result.files.isEmpty) {
      return null;
    }

    final file = result.files.single;
    final extension = (file.extension ?? '').trim().toLowerCase();
    final name = file.name.trim();
    final resolvedName = name.isEmpty
        ? (extension.isEmpty ? 'upload' : 'upload.$extension')
        : name;

    return PickedTranscriptFile(
      name: resolvedName,
      extension: extension,
      path: file.path,
      bytes: file.bytes,
    );
  }
}
