class DetectionSettings {
  DetectionSettings({
    required this.smsDetectionEnabled,
    required this.callDetectionEnabled,
  });

  final bool smsDetectionEnabled;
  final bool callDetectionEnabled;

  factory DetectionSettings.defaults() {
    return DetectionSettings(
      smsDetectionEnabled: true,
      callDetectionEnabled: true,
    );
  }

  factory DetectionSettings.fromJson(Map<String, dynamic>? json) {
    return DetectionSettings(
      smsDetectionEnabled: (json?['sms_detection_enabled'] as bool?) ?? true,
      callDetectionEnabled: (json?['call_detection_enabled'] as bool?) ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'sms_detection_enabled': smsDetectionEnabled,
      'call_detection_enabled': callDetectionEnabled,
    };
  }

  DetectionSettings copyWith({
    bool? smsDetectionEnabled,
    bool? callDetectionEnabled,
  }) {
    return DetectionSettings(
      smsDetectionEnabled: smsDetectionEnabled ?? this.smsDetectionEnabled,
      callDetectionEnabled: callDetectionEnabled ?? this.callDetectionEnabled,
    );
  }
}
