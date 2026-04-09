class SmsPredictRequest {
  SmsPredictRequest({required this.text});

  final String text;

  Map<String, dynamic> toJson() {
    return {'text': text};
  }
}

class SmsPredictResponse {
  SmsPredictResponse({
    required this.label,
    required this.spamProbability,
    required this.threshold,
    required this.riskLevel,
    required this.reasonFlags,
    this.recommendedAction = '',
    required this.modelVersion,
  });

  final String label;
  final double spamProbability;
  final double threshold;
  final String riskLevel;
  final List<String> reasonFlags;
  final String recommendedAction;
  final String modelVersion;

  double get probabilityPercent {
    final percent = spamProbability * 100;
    if (percent.isNaN || percent.isInfinite) {
      return 0.0;
    }
    return percent.clamp(0.0, 100.0).toDouble();
  }

  factory SmsPredictResponse.fromJson(Map<String, dynamic> json) {
    final rawProbability = _asDouble(
      json['probability'] ??
          json['spam_probability'] ??
          json['probability_or_score'],
    );
    final normalizedProbability = _normalizeProbability(rawProbability);

    return SmsPredictResponse(
      label: _asString(json['label']) ?? 'unknown',
      spamProbability: normalizedProbability,
      threshold: _asDouble(json['threshold']),
      riskLevel:
          _asString(json['riskLevel']) ??
          _asString(json['risk_level']) ??
          'unknown',
      reasonFlags: _asStringList(json['flags'] ?? json['reason_flags']),
      recommendedAction:
          _asString(json['recommendedAction'] ?? json['recommended_action']) ??
          '',
      modelVersion:
          _asString(json['modelVersion']) ??
          _asString(json['model_version']) ??
          'unknown',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'label': label,
      'probability': spamProbability,
      'riskLevel': riskLevel,
      'flags': reasonFlags,
      'recommendedAction': recommendedAction,
      'modelVersion': modelVersion,
      // Legacy keys retained for compatibility with older consumers.
      'spam_probability': spamProbability,
      'threshold': threshold,
      'risk_level': riskLevel,
      'reason_flags': reasonFlags,
      'model_version': modelVersion,
    };
  }
}

double _asDouble(dynamic input) {
  if (input is num) {
    return input.toDouble();
  }
  return double.tryParse(input?.toString() ?? '') ?? 0.0;
}

String? _asString(dynamic input) {
  final value = input?.toString().trim();
  if (value == null || value.isEmpty) {
    return null;
  }
  return value;
}

List<String> _asStringList(dynamic input) {
  if (input is List<dynamic>) {
    return input.map((e) => e.toString()).toList(growable: false);
  }
  final single = _asString(input);
  if (single == null) {
    return const <String>[];
  }
  return <String>[single];
}

double _normalizeProbability(double value) {
  if (value.isNaN || value.isInfinite) {
    return 0.0;
  }
  if (value < 0) {
    return 0.0;
  }
  if (value <= 1.0) {
    return value;
  }
  if (value <= 100.0) {
    return value / 100.0;
  }
  return 1.0;
}
