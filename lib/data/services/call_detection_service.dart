import 'package:cybershield_ai/core/constants/endpoints.dart';
import 'package:cybershield_ai/core/network/api_client.dart';
import 'package:cybershield_ai/core/network/api_exception.dart';
import 'package:cybershield_ai/data/models/call_models.dart';
import 'package:cybershield_ai/data/services/file_upload_service.dart';
import 'package:http_parser/http_parser.dart';

class CallDetectionService {
  CallDetectionService(this._apiClient);

  final ApiClient _apiClient;

  static const Set<String> _supportedAudioExtensions = <String>{
    'mp3',
    'wav',
    'm4a',
    'aac',
    'ogg',
    'opus',
    'webm',
    'amr',
    'flac',
  };

  Future<CallChunkPredictResponse> predictChunk(
    CallChunkPredictRequest request,
  ) async {
    final json = await _apiClient.postJson(
      Endpoints.predictCallChunk,
      body: request.toJson(),
    );
    return CallChunkPredictResponse.fromJson(json);
  }

  Future<String> transcribeAudio(PickedTranscriptFile audioFile) async {
    _validateAudioFile(audioFile);

    try {
      return await _transcribeWithEndpoint(Endpoints.transcribeAudio, audioFile);
    } on ApiException catch (error) {
      final shouldTryFallback =
          error.statusCode == 404 ||
          error.statusCode == 405 ||
          error.kind == ApiExceptionKind.invalidResponse;

      if (!shouldTryFallback) {
        rethrow;
      }
    }

    return _transcribeWithEndpoint(Endpoints.transcribeCallAudio, audioFile);
  }

  Future<String> _transcribeWithEndpoint(
    String endpoint,
    PickedTranscriptFile audioFile,
  ) async {
    final payload = await _apiClient.postMultipart(
      endpoint,
      fileField: 'file',
      fileName: audioFile.name,
      filePath: audioFile.path,
      fileBytes: audioFile.bytes,
      contentType: _contentTypeForExtension(audioFile.extension),
    );

    final transcript = _extractTranscript(payload);
    if (transcript.isEmpty) {
      throw ApiException(
        message: 'Transcription failed: backend returned empty transcript text.',
        kind: ApiExceptionKind.invalidResponse,
      );
    }

    return transcript;
  }

  MediaType? _contentTypeForExtension(String extension) {
    switch (extension.trim().toLowerCase()) {
      case 'opus':
      case 'ogg':
        return MediaType('audio', 'ogg');
      case 'mp3':
        return MediaType('audio', 'mpeg');
      case 'wav':
        return MediaType('audio', 'wav');
      case 'm4a':
        return MediaType('audio', 'mp4');
      case 'aac':
        return MediaType('audio', 'aac');
      case 'webm':
        return MediaType('audio', 'webm');
      case 'amr':
        return MediaType('audio', 'amr');
      case 'flac':
        return MediaType('audio', 'flac');
      default:
        return null;
    }
  }

  void _validateAudioFile(PickedTranscriptFile audioFile) {
    if (!audioFile.hasReadableContent) {
      throw ApiException(
        message: 'Invalid audio file. Could not read selected file content.',
        kind: ApiExceptionKind.invalidResponse,
      );
    }

    final extension = audioFile.extension.trim().toLowerCase();
    if (extension.isEmpty || !_supportedAudioExtensions.contains(extension)) {
      throw ApiException(
        message:
            'Invalid audio file format. Use one of: ${_supportedAudioExtensions.join(', ')}.',
        kind: ApiExceptionKind.invalidResponse,
      );
    }
  }

  String _extractTranscript(Map<String, dynamic> payload) {
    final topLevel = _firstTranscriptMatch(payload);
    if (topLevel.isNotEmpty) {
      return topLevel;
    }

    final nested = payload['data'];
    if (nested is Map<String, dynamic>) {
      return _firstTranscriptMatch(nested);
    }

    return '';
  }

  String _firstTranscriptMatch(Map<String, dynamic> payload) {
    const keys = <String>[
      'transcript_text',
      'transcript',
      'text',
      'transcription',
      'recognized_text',
      'result',
    ];

    for (final key in keys) {
      final value = payload[key]?.toString().trim() ?? '';
      if (value.isNotEmpty) {
        return value;
      }
    }

    return '';
  }
}
