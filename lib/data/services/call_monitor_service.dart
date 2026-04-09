import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:phone_state/phone_state.dart';

enum LiveCallState { idle, incoming, outgoing, active, ended }

class CallMonitorEvent {
  CallMonitorEvent({required this.state, this.phoneNumber, this.duration});

  final LiveCallState state;
  final String? phoneNumber;
  final Duration? duration;
}

abstract class CallMonitorService {
  bool get isSupported;

  Stream<CallMonitorEvent> callStateStream();
}

class AndroidCallMonitorService implements CallMonitorService {
  @override
  bool get isSupported => !kIsWeb && Platform.isAndroid;

  @override
  Stream<CallMonitorEvent> callStateStream() {
    if (!isSupported) {
      return const Stream<CallMonitorEvent>.empty();
    }

    return PhoneState.stream.map((phoneState) {
      return CallMonitorEvent(
        state: _mapStatus(phoneState.status),
        phoneNumber: phoneState.number,
        duration: phoneState.duration,
      );
    });
  }

  LiveCallState _mapStatus(PhoneStateStatus status) {
    switch (status) {
      case PhoneStateStatus.CALL_INCOMING:
        return LiveCallState.incoming;
      case PhoneStateStatus.CALL_OUTGOING:
        return LiveCallState.outgoing;
      case PhoneStateStatus.CALL_STARTED:
        return LiveCallState.active;
      case PhoneStateStatus.CALL_ENDED:
        return LiveCallState.ended;
      case PhoneStateStatus.NOTHING:
        return LiveCallState.idle;
    }
  }
}

class DisabledCallMonitorService implements CallMonitorService {
  @override
  bool get isSupported => false;

  @override
  Stream<CallMonitorEvent> callStateStream() {
    return const Stream<CallMonitorEvent>.empty();
  }
}
