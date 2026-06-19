import 'dart:io';

import 'package:cybershield_ai/data/models/device_logs.dart';
import 'package:flutter/foundation.dart';
import 'package:telephony/telephony.dart';

abstract class SmsLogService {
  bool get isSupported;

  Future<List<DeviceSmsLog>> fetchInboxMessages({int limit = 200});
}

class AndroidSmsLogService implements SmsLogService {
  AndroidSmsLogService({Telephony? telephony})
    : _telephony = telephony ?? Telephony.instance;

  final Telephony _telephony;

  @override
  bool get isSupported => !kIsWeb && Platform.isAndroid;

  @override
  Future<List<DeviceSmsLog>> fetchInboxMessages({int limit = 200}) async {
    if (!isSupported) {
      return const <DeviceSmsLog>[];
    }

    // Do not pass explicit columns here; some telephony plugin versions
    // emit per-column logs on every query, which creates noisy startup output.
    final raw = await _telephony.getInboxSms(
      sortOrder: <OrderBy>[OrderBy(SmsColumn.DATE, sort: Sort.DESC)],
    );

    final logs = <DeviceSmsLog>[];
    for (final message in raw) {
      final body = (message.body ?? '').trim();
      if (body.isEmpty) {
        continue;
      }

      final sender = (message.address ?? 'unknown_sender').trim();
      final timestampMillis = message.date ?? message.dateSent ?? 0;
      final timestamp = timestampMillis > 0
          ? DateTime.fromMillisecondsSinceEpoch(timestampMillis)
          : DateTime.now();

      final smsId =
          message.id?.toString() ??
          '${timestamp.microsecondsSinceEpoch}_${logs.length}';

      logs.add(
        DeviceSmsLog(
          id: smsId,
          sender: sender.isEmpty ? 'unknown_sender' : sender,
          messageText: body,
          timestamp: timestamp,
        ),
      );

      if (logs.length >= limit) {
        break;
      }
    }

    return logs;
  }
}

class DisabledSmsLogService implements SmsLogService {
  @override
  bool get isSupported => false;

  @override
  Future<List<DeviceSmsLog>> fetchInboxMessages({int limit = 200}) async {
    return const <DeviceSmsLog>[];
  }
}
