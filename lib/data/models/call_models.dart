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
    final payload = _resolveCallPayload(json);

    final parsedLabel =
        _asString(payload['label']) ??
        _asString(payload['prediction']) ??
        _asString(payload['classification']) ??
        '';
    final parsedRiskLevel =
        _asString(payload['riskLevel']) ??
        _asString(payload['risk_level']) ??
        'unknown';

    final hasProbabilityValue = _hasValueForAnyKey(payload, <String>[
      'probability',
      'overallRisk',
      'overall_risk',
      'confidence',
    ]);
    final hasChunkRiskValue = _hasValueForAnyKey(payload, <String>[
      'chunkRisk',
      'chunk_risk',
      'chunkRiskScore',
      'chunk_risk_score',
    ]);

    final parsedProbability = _normalizeProbability(
      _asDouble(
        payload['probability'] ??
            payload['overallRisk'] ??
            payload['overall_risk'] ??
            payload['confidence'],
      ),
    );
    final parsedChunkRiskRaw = _normalizeProbability(
      _asDouble(
        payload['chunkRisk'] ??
            payload['chunk_risk'] ??
            payload['chunkRiskScore'] ??
            payload['chunk_risk_score'],
      ),
    );
    final parsedChunkRisk = hasChunkRiskValue
        ? parsedChunkRiskRaw
        : parsedProbability;

    final resolvedOverallRisk = hasProbabilityValue
        ? parsedProbability
        : parsedChunkRisk;

    final parsedWarning =
        _asBool(payload['warning']) ?? _deriveWarning(parsedLabel, parsedRiskLevel);

    return CallChunkPredictResponse(
      label: parsedLabel,
      chunkRisk: parsedChunkRisk,
      overallRisk: resolvedOverallRisk,
      riskLevel: parsedRiskLevel,
      warning: parsedWarning,
      signals: _asStringList(payload['flags'] ?? payload['signals']),
      recommendedAction:
          _asString(
            payload['recommendedAction'] ?? payload['recommended_action'],
          ) ??
          '',
      callSessionId:
          _asString(
            payload['callSessionId'] ??
                payload['call_session_id'] ??
                payload['call_id'],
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

Map<String, dynamic> _resolveCallPayload(Map<String, dynamic> json) {
  if (_looksLikeCallResultPayload(json)) {
    return json;
  }

  const nestedKeys = <String>[
    'data',
    'result',
    'prediction',
    'analysis',
    'payload',
    'response',
  ];

  for (final key in nestedKeys) {
    final nested = json[key];
    if (nested is Map<String, dynamic> && _looksLikeCallResultPayload(nested)) {
      return nested;
    }
  }

  return json;
}

bool _looksLikeCallResultPayload(Map<String, dynamic> json) {
  return _hasValueForAnyKey(json, <String>[
    'label',
    'probability',
    'overallRisk',
    'overall_risk',
    'chunkRisk',
    'chunk_risk',
    'riskLevel',
    'risk_level',
    'flags',
    'signals',
    'recommendedAction',
    'recommended_action',
    'callSessionId',
    'call_session_id',
  ]);
}

bool _hasValueForAnyKey(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    if (!json.containsKey(key)) {
      continue;
    }
    final value = json[key];
    if (value == null) {
      continue;
    }
    if (value is String && value.trim().isEmpty) {
      continue;
    }
    return true;
  }
  return false;
}

double _asDouble(dynamic input) {
  if (input is num) {
    return input.toDouble();
  }

  if (input is Map<String, dynamic>) {
    final nestedValue =
        input['value'] ?? input['score'] ?? input['probability'] ?? input['confidence'];
    if (nestedValue != null) {
      return _asDouble(nestedValue);
    }
  }

  final raw = input?.toString() ?? '';
  if (raw.trim().isEmpty) {
    return 0.0;
  }

  final sanitized = raw.replaceAll('%', '').trim();
  return double.tryParse(sanitized) ?? 0.0;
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
