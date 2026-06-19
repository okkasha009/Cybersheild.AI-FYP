import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cybershield_ai/core/config/api_config.dart';
import 'package:cybershield_ai/core/network/api_exception.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

class ApiClient {
  ApiClient({String? baseUrl, http.Client? httpClient})
    : _baseUrl = baseUrl ?? ApiConfig.fraudBaseUrl,
      _httpClient = httpClient ?? http.Client();

  final String _baseUrl;
  final http.Client _httpClient;

  Map<String, String> _headers({bool includeJsonContentType = true}) {
    final headers = <String, String>{
      HttpHeaders.acceptHeader: 'application/json',
    };

    if (includeJsonContentType) {
      headers[HttpHeaders.contentTypeHeader] = 'application/json';
    }

    final fraudApiKey = ApiConfig.fraudApiKey;
    if (fraudApiKey.isNotEmpty) {
      headers['x-api-key'] = fraudApiKey;
    }

    return headers;
  }

  Future<Map<String, dynamic>> getJson(String path) async {
    final uri = Uri.parse('$_baseUrl$path');
    try {
      if (ApiConfig.isDev) {
        debugPrint('GET $uri');
      }

      final response = await _httpClient
          .get(uri, headers: _headers())
          .timeout(Duration(milliseconds: ApiConfig.connectTimeoutMs));

      return _decodeAndValidate(response);
    } on TimeoutException {
      throw ApiException(
        message: 'Request timed out. Please try again.',
        kind: ApiExceptionKind.timeout,
      );
    } on SocketException {
      throw ApiException(
        message: 'No internet or backend unreachable.',
        kind: ApiExceptionKind.connection,
      );
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException(
        message: 'Unexpected network error.',
        kind: ApiExceptionKind.unknown,
      );
    }
  }

  Future<Map<String, dynamic>> postJson(
    String path, {
    required Map<String, dynamic> body,
  }) async {
    final uri = Uri.parse('$_baseUrl$path');

    try {
      if (ApiConfig.isDev) {
        debugPrint('POST $uri body=${jsonEncode(body)}');
      }

      final response = await _httpClient
          .post(uri, headers: _headers(), body: jsonEncode(body))
          .timeout(Duration(milliseconds: ApiConfig.receiveTimeoutMs));

      return _decodeAndValidate(response);
    } on TimeoutException {
      throw ApiException(
        message: 'Request timed out. Please try again.',
        kind: ApiExceptionKind.timeout,
      );
    } on SocketException {
      throw ApiException(
        message: 'No internet or backend unreachable.',
        kind: ApiExceptionKind.connection,
      );
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException(
        message: 'Unexpected network error.',
        kind: ApiExceptionKind.unknown,
      );
    }
  }

  Future<Map<String, dynamic>> postMultipart(
    String path, {
    required String fileField,
    required String fileName,
    String? filePath,
    List<int>? fileBytes,
    Map<String, String> fields = const <String, String>{},
    MediaType? contentType,
  }) async {
    final uri = Uri.parse('$_baseUrl$path');

    if ((filePath == null || filePath.trim().isEmpty) &&
        (fileBytes == null || fileBytes.isEmpty)) {
      throw ApiException(
        message: 'Selected file content is empty.',
        kind: ApiExceptionKind.invalidResponse,
      );
    }

    try {
      if (ApiConfig.isDev) {
        debugPrint('POST multipart $uri fileField=$fileField');
      }

      final request = http.MultipartRequest('POST', uri)
        ..headers.addAll(_headers(includeJsonContentType: false))
        ..fields.addAll(fields);

      final normalizedPath = filePath?.trim();
      if (normalizedPath != null && normalizedPath.isNotEmpty) {
        request.files.add(
          await http.MultipartFile.fromPath(
            fileField,
            normalizedPath,
            filename: fileName,
            contentType: contentType,
          ),
        );
      } else {
        request.files.add(
          http.MultipartFile.fromBytes(
            fileField,
            fileBytes!,
            filename: fileName,
            contentType: contentType,
          ),
        );
      }

      final streamedResponse = await _httpClient
          .send(request)
          .timeout(Duration(milliseconds: ApiConfig.receiveTimeoutMs));
      final raw = await streamedResponse.stream.bytesToString();
      return _decodeAndValidateRaw(streamedResponse.statusCode, raw);
    } on TimeoutException {
      throw ApiException(
        message: 'Request timed out. Please try again.',
        kind: ApiExceptionKind.timeout,
      );
    } on SocketException {
      throw ApiException(
        message: 'No internet or backend unreachable.',
        kind: ApiExceptionKind.connection,
      );
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException(
        message: 'Unexpected network error.',
        kind: ApiExceptionKind.unknown,
      );
    }
  }

  Map<String, dynamic> _decodeAndValidate(http.Response response) {
    return _decodeAndValidateRaw(response.statusCode, response.body);
  }

  Map<String, dynamic> _decodeAndValidateRaw(int status, String raw) {

    if (status == 401 || status == 403) {
      throw ApiException(
        message: 'Request unauthorized.',
        statusCode: status,
        kind: ApiExceptionKind.unauthorized,
      );
    }

    if (status < 200 || status >= 300) {
      throw ApiException(
        message: 'Server error ($status).',
        statusCode: status,
        kind: ApiExceptionKind.server,
      );
    }

    if (raw.isEmpty) {
      return <String, dynamic>{};
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      throw const FormatException('Expected JSON object.');
    } catch (_) {
      throw ApiException(
        message: 'Invalid server response format.',
        statusCode: status,
        kind: ApiExceptionKind.invalidResponse,
      );
    }
  }

  void dispose() {
    _httpClient.close();
  }
}
