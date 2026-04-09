class CallChunkPredictRequest {
  CallChunkPredictRequest({
    required this.callId,
    required this.phoneNumber,
    required this.textChunk,
  });

  final String callId;
  final String phoneNumber;
  final String textChunk;

  Map<String, dynamic> toJson() {
    return {
      'call_id': callId,
      'phone_number': phoneNumber,
      'text_chunk': textChunk,
    };
  }
}

class CallChunkPredictResponse {
  CallChunkPredictResponse({
    required this.label,
    required this.chunkRisk,
    required this.overallRisk,
    required this.riskLevel,
    required this.warning,
    required this.signals,
    required this.recommendedAction,
    required this.callSessionId,
  });

  final String label;
  final double chunkRisk;
  final double overallRisk;
  final String riskLevel;
  final bool warning;
  final List<String> signals;
  final String recommendedAction;
  final String callSessionId;

  double get probability => overallRisk;
  List<String> get flags => signals;

  double get probabilityPercent => _toPercent(probability);
  double get chunkRiskPercent => _toPercent(chunkRisk);

  factory CallChunkPredictResponse.fromJson(Map<String, dynamic> json) {
    final parsedLabel =
        _asString(json['label']) ??
        _asString(json['prediction']) ??
        _asString(json['classification']) ??
        '';
    final parsedRiskLevel =
        _asString(json['riskLevel']) ?? _asString(json['risk_level']) ?? 'unknown';

    final parsedProbability = _normalizeProbability(
      _asDouble(
        json['probability'] ?? json['overallRisk'] ?? json['overall_risk'],
      ),
    );
    final parsedChunkRisk = _normalizeProbability(
      _asDouble(json['chunkRisk'] ?? json['chunk_risk']),
    );

    final parsedWarning =
        _asBool(json['warning']) ?? _deriveWarning(parsedLabel, parsedRiskLevel);

    return CallChunkPredictResponse(
      label: parsedLabel,
      chunkRisk: parsedChunkRisk,
      overallRisk: parsedProbability,
      riskLevel: parsedRiskLevel,
      warning: parsedWarning,
      signals: _asStringList(json['flags'] ?? json['signals']),
      recommendedAction:
          _asString(json['recommendedAction'] ?? json['recommended_action']) ??
          '',
      callSessionId:
          _asString(
            json['callSessionId'] ?? json['call_session_id'] ?? json['call_id'],
          ) ??
          '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'label': label,
      'probability': probability,
      'chunkRisk': chunkRisk,
      'riskLevel': riskLevel,
      'flags': flags,
      'recommendedAction': recommendedAction,
      'callSessionId': callSessionId,
      // Legacy keys retained for compatibility with older consumers.
      'chunk_risk': chunkRisk,
      'overall_risk': overallRisk,
      'risk_level': riskLevel,
      'warning': warning,
      'signals': signals,
      'recommended_action': recommendedAction,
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

bool? _asBool(dynamic input) {
  if (input is bool) {
    return input;
  }
  if (input is num) {
    return input != 0;
  }
  final value = _asString(input)?.toLowerCase();
  if (value == null) {
    return null;
  }
  if (value == 'true' || value == 'yes' || value == '1') {
    return true;
  }
  if (value == 'false' || value == 'no' || value == '0') {
    return false;
  }
  return null;
}

bool _deriveWarning(String label, String riskLevel) {
  final labelLower = label.toLowerCase();
  final riskLower = riskLevel.toLowerCase();
  return riskLower == 'high' ||
      labelLower.contains('spam') ||
      labelLower.contains('scam') ||
      labelLower.contains('fraud');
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

double _toPercent(double normalizedProbability) {
  final percent = normalizedProbability * 100;
  if (percent.isNaN || percent.isInfinite) {
    return 0.0;
  }
  return percent.clamp(0.0, 100.0).toDouble();
}
