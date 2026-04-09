import 'dart:io';

import 'package:call_log/call_log.dart';
import 'package:cybershield_ai/data/models/device_logs.dart';
import 'package:flutter/foundation.dart';

abstract class CallLogService {
  bool get isSupported;

  Future<List<DeviceCallLogEntry>> fetchRecentCalls({int limit = 200});
}

class AndroidCallLogService implements CallLogService {
  @override
  bool get isSupported => !kIsWeb && Platform.isAndroid;

  @override
  Future<List<DeviceCallLogEntry>> fetchRecentCalls({int limit = 200}) async {
    if (!isSupported) {
      return const <DeviceCallLogEntry>[];
    }

    final records = await CallLog.get();
    final calls =
        records
            .map((entry) {
              final timestampMillis = entry.timestamp ?? 0;
              final timestamp = timestampMillis > 0
                  ? DateTime.fromMillisecondsSinceEpoch(timestampMillis)
                  : DateTime.now();

              final number = (entry.number ?? '').trim();
              final id =
                  entry.id ??
                  '${number.isEmpty ? 'unknown' : number}_${timestamp.millisecondsSinceEpoch}';

              return DeviceCallLogEntry(
                id: id,
                phoneNumber: number.isEmpty ? 'unknown_number' : number,
                callerName: entry.name,
                callType: _callTypeLabel(entry.callType),
                durationSeconds: entry.duration ?? 0,
                timestamp: timestamp,
              );
            })
            .toList(growable: false)
          ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

    if (calls.length <= limit) {
      return calls;
    }
    return calls.take(limit).toList(growable: false);
  }

  String _callTypeLabel(CallType? type) {
    switch (type) {
      case CallType.incoming:
        return 'incoming';
      case CallType.outgoing:
        return 'outgoing';
      case CallType.missed:
        return 'missed';
      case CallType.rejected:
        return 'rejected';
      case CallType.blocked:
        return 'blocked';
      case CallType.voiceMail:
        return 'voicemail';
      case CallType.answeredExternally:
        return 'answered_externally';
      case CallType.wifiIncoming:
        return 'wifi_incoming';
      case CallType.wifiOutgoing:
        return 'wifi_outgoing';
      case CallType.unknown:
      case null:
        return 'unknown';
    }
  }
}

class DisabledCallLogService implements CallLogService {
  @override
  bool get isSupported => false;

  @override
  Future<List<DeviceCallLogEntry>> fetchRecentCalls({int limit = 200}) async {
    return const <DeviceCallLogEntry>[];
  }
}
