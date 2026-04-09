abstract class TranscriptSourceService {
  Future<bool> initialize();
  Future<bool> startListening();
  Future<void> stopListening();
  Stream<String> transcriptChunks();
  Stream<String> errors();
  bool get isSupported;
  String get sourceLabel;
}

class MockTranscriptSourceService implements TranscriptSourceService {
  MockTranscriptSourceService({List<String>? chunks})
    : _chunks =
          chunks ??
          <String>[
            'Hello, I am calling from your bank security department.',
            'Your account has suspicious activity and needs immediate verification.',
            'Please share your OTP code now so we can secure your account.',
          ];

  final List<String> _chunks;

  @override
  bool get isSupported => true;

  @override
  String get sourceLabel => 'Demo transcript source';

  @override
  Future<bool> initialize() async => true;

  @override
  Future<bool> startListening() async => true;

  @override
  Future<void> stopListening() async {}

  @override
  Stream<String> errors() => const Stream<String>.empty();

  @override
  Stream<String> transcriptChunks() async* {
    for (final chunk in _chunks) {
      await Future<void>.delayed(const Duration(seconds: 2));
      yield chunk;
    }
  }
}
