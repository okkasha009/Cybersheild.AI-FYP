import 'dart:convert';
import 'dart:io';

import 'package:cybershield_ai/data/services/file_upload_service.dart';

class TranscriptFileService {
  Future<String> readTextContent(PickedTranscriptFile file) async {
    final inMemoryBytes = file.bytes;
    if (inMemoryBytes != null && inMemoryBytes.isNotEmpty) {
      return _normalizeContent(
        utf8.decode(inMemoryBytes, allowMalformed: true),
      );
    }

    final path = file.path;
    if (path == null || path.isEmpty) {
      throw const FileSystemException(
        'Selected text file path is unavailable.',
      );
    }

    final onDiskBytes = await File(path).readAsBytes();
    return _normalizeContent(utf8.decode(onDiskBytes, allowMalformed: true));
  }

  String _normalizeContent(String content) {
    return content.replaceAll('\r\n', '\n').trim();
  }
}
