class ReportScamRequest {
  ReportScamRequest({
    required this.itemId,
    required this.type,
    required this.phoneNumber,
    required this.content,
    required this.predictionLabel,
    required this.probability,
    required this.extraNotes,
  });

  final String itemId;
  final String type;
  final String phoneNumber;
  final String content;
  final String predictionLabel;
  final double probability;
  final String extraNotes;

  Map<String, dynamic> toJson() {
    return {
      'item_id': itemId,
      'type': type,
      'phone_number': phoneNumber,
      'content': content,
      'prediction_label': predictionLabel,
      'probability': probability,
      'extra_notes': extraNotes,
    };
  }
}

class ReportScamResponse {
  ReportScamResponse({required this.success, required this.message});

  final bool success;
  final String message;

  factory ReportScamResponse.fromJson(Map<String, dynamic> json) {
    return ReportScamResponse(
      success: json['success'] == true,
      message: (json['message'] as String?) ?? 'Unknown response',
    );
  }

  Map<String, dynamic> toJson() {
    return {'success': success, 'message': message};
  }
}
