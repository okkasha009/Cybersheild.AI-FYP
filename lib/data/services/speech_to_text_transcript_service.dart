import 'dart:async';

import 'package:cybershield_ai/data/services/transcript_source_service.dart';
import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

class SpeechToTextTranscriptService implements TranscriptSourceService {
  SpeechToTextTranscriptService({SpeechToText? speechToText})
    : _speechToText = speechToText ?? SpeechToText();

  final SpeechToText _speechToText;
  final StreamController<String> _chunkController =
      StreamController<String>.broadcast();
  final StreamController<String> _errorController =
      StreamController<String>.broadcast();

  bool _initialized = false;
  bool _listening = false;
  bool _supported = false;

  String _lastRecognizedText = '';
  String _lastEmittedChunk = '';
  DateTime _lastEmitAt = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  bool get isSupported => _supported;

  @override
  String get sourceLabel => 'Microphone speech recognition';

  @override
  Future<bool> initialize() async {
    if (_initialized) {
      return _supported;
    }

    try {
      _supported = await _speechToText.initialize(
        onError: _onSpeechError,
        onStatus: _onSpeechStatus,
        debugLogging: kDebugMode,
      );
      _initialized = true;
      if (!_supported) {
        _errorController.add(
          'Speech recognition is unavailable on this device.',
        );
      }
      return _supported;
    } catch (_) {
      _supported = false;
      _initialized = true;
      _errorController.add('Failed to initialize speech recognition.');
      return false;
    }
  }

  @override
  Future<bool> startListening() async {
    final ready = await initialize();
    if (!ready) {
      return false;
    }

    if (_listening) {
      return true;
    }

    try {
      _lastRecognizedText = '';
      _lastEmittedChunk = '';
      _lastEmitAt = DateTime.fromMillisecondsSinceEpoch(0);

      await _speechToText.listen(
        onResult: _onSpeechResult,
        partialResults: true,
        cancelOnError: false,
        listenFor: const Duration(minutes: 2),
      );
      _listening = true;
      return true;
    } catch (_) {
      _errorController.add(
        'Could not start microphone listening. Check permissions.',
      );
      return false;
    }
  }

  @override
  Future<void> stopListening() async {
    if (!_initialized) {
      return;
    }

    try {
      await _speechToText.stop();
    } catch (_) {
      // Keep shutdown safe even if plugin state has changed.
    }
    _listening = false;
  }

  @override
  Stream<String> transcriptChunks() => _chunkController.stream;

  @override
  Stream<String> errors() => _errorController.stream;

  void _onSpeechError(SpeechRecognitionError error) {
    _errorController.add(error.errorMsg);
  }

  void _onSpeechStatus(String status) {
    if (status == 'notListening' || status == 'done') {
      _listening = false;
    }
  }

  void _onSpeechResult(SpeechRecognitionResult result) {
    final text = result.recognizedWords.trim();
    if (text.isEmpty || text == _lastRecognizedText) {
      return;
    }
    _lastRecognizedText = text;

    final now = DateTime.now();
    final shouldEmit =
        result.finalResult ||
        now.difference(_lastEmitAt) >= const Duration(milliseconds: 1800);

    if (!shouldEmit) {
      return;
    }

    final chunk = _extractChunk(text);
    if (chunk.isEmpty || chunk == _lastEmittedChunk) {
      return;
    }

    _lastEmittedChunk = chunk;
    _lastEmitAt = now;
    _chunkController.add(chunk);
  }

  String _extractChunk(String currentText) {
    if (_lastEmittedChunk.isEmpty) {
      return currentText;
    }

    if (currentText.startsWith(_lastEmittedChunk)) {
      return currentText.substring(_lastEmittedChunk.length).trim();
    }

    return currentText;
  }

  void dispose() {
    _chunkController.close();
    _errorController.close();
  }
}
