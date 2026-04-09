import 'dart:convert';
import 'dart:io';

import 'package:cybershield_ai/core/config/api_config.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

class ImageDetectionResult {
  final String label;
  final double probability;
  final String decisionSource;

  const ImageDetectionResult({
    required this.label,
    required this.probability,
    this.decisionSource = '',
  });

  static double _parseProbability(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }

    if (value is String) {
      return double.tryParse(value) ?? 0.0;
    }

    return 0.0;
  }

  factory ImageDetectionResult.fromJson(Map<String, dynamic> json) {
    return ImageDetectionResult(
      label: (json['label'] ?? '').toString(),
      probability: _parseProbability(json['probability']),
      decisionSource: (json['decision_source'] ?? '').toString(),
    );
  }
}

class ImageDetectionService {
  // Dedicated image backend. Keep separate from SMS/call fraud backend.
  static const String baseUrl = 'http://192.168.18.19:8002';

  MediaType _detectImageMediaType(String imagePath) {
    final dotIndex = imagePath.lastIndexOf('.');
    final extension = dotIndex == -1
        ? ''
        : imagePath.substring(dotIndex + 1).toLowerCase();

    switch (extension) {
      case 'jpg':
      case 'jpeg':
        return MediaType('image', 'jpeg');
      case 'png':
        return MediaType('image', 'png');
      case 'webp':
        return MediaType('image', 'webp');
      default:
        // Keep this as an image MIME type to work better with strict backend checks.
        return MediaType('image', 'jpeg');
    }
  }

  String _extractFilename(String imagePath) {
    final normalizedPath = imagePath.replaceAll('\\', '/');
    final parts = normalizedPath.split('/');
    return parts.isNotEmpty ? parts.last : 'upload.jpg';
  }

  Future<ImageDetectionResult> predictImage(File imageFile) async {
    if (!await imageFile.exists()) {
      throw const FileSystemException('Selected image file does not exist.');
    }

    final fileLength = await imageFile.length();
    if (fileLength == 0) {
      throw const HttpException('Selected image file is empty.');
    }

    final uri = Uri.parse('${ApiConfig.imageBaseUrl}/predict_image');
    final mediaType = _detectImageMediaType(imageFile.path);
    final filename = _extractFilename(imageFile.path);

    // Use MultipartRequest because backend expects multipart/form-data.
    final request = http.MultipartRequest('POST', uri)
      ..files.add(
        await http.MultipartFile.fromPath(
          'file',
          imageFile.path,
          filename: filename,
          contentType: mediaType,
        ),
      );

    final streamedResponse = await request.send();
    final responseBody = await streamedResponse.stream.bytesToString();

    if (streamedResponse.statusCode == 200) {
      final decoded = jsonDecode(responseBody) as Map<String, dynamic>;
      return ImageDetectionResult.fromJson(decoded);
    }

    throw HttpException(
      'Request failed with status ${streamedResponse.statusCode}: $responseBody',
    );
  }
}
