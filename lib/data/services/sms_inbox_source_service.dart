class SmsInboxMessage {
  SmsInboxMessage({
    required this.sender,
    required this.body,
    required this.receivedAt,
  });

  final String sender;
  final String body;
  final DateTime receivedAt;
}

abstract class SmsInboxSourceService {
  bool get isSupported;
  bool get enabledByDefault;

  Future<bool> requestPermissions();
  Stream<SmsInboxMessage> inboxMessages();
}

class DisabledSmsInboxSourceService implements SmsInboxSourceService {
  @override
  bool get isSupported => false;

  @override
  bool get enabledByDefault => false;

  @override
  Future<bool> requestPermissions() async => false;

  @override
  Stream<SmsInboxMessage> inboxMessages() =>
      const Stream<SmsInboxMessage>.empty();
}
