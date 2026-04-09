class DeviceSmsLog {
  DeviceSmsLog({
    required this.id,
    required this.sender,
    required this.messageText,
    required this.timestamp,
    this.contactName,
  });

  final String id;
  final String sender;
  final String messageText;
  final DateTime timestamp;
  final String? contactName;

  String get displaySender {
    final name = contactName?.trim();
    if (name != null && name.isNotEmpty) {
      return name;
    }
    final value = sender.trim();
    return value.isEmpty ? 'unknown_sender' : value;
  }
}

class DeviceCallLogEntry {
  DeviceCallLogEntry({
    required this.id,
    required this.phoneNumber,
    required this.callType,
    required this.durationSeconds,
    required this.timestamp,
    this.callerName,
    this.transcriptText,
  });

  final String id;
  final String phoneNumber;
  final String callType;
  final int durationSeconds;
  final DateTime timestamp;
  final String? callerName;
  final String? transcriptText;

  String get displayCaller {
    final name = callerName?.trim();
    if (name != null && name.isNotEmpty) {
      return name;
    }
    final number = phoneNumber.trim();
    return number.isEmpty ? 'unknown_number' : number;
  }
}
