import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

enum AppPermissionStatus {
  granted,
  denied,
  permanentlyDenied,
  restricted,
  limited,
  unavailable,
}

class PermissionService {
  bool get isAndroid => !kIsWeb && Platform.isAndroid;

  Future<AppPermissionStatus> getSmsPermissionStatus() {
    return _statusFor(Permission.sms);
  }

  Future<AppPermissionStatus> requestSmsPermission() {
    return _request(Permission.sms);
  }

  Future<AppPermissionStatus> getCallLogPermissionStatus() {
    return _statusFor(Permission.phone);
  }

  Future<AppPermissionStatus> requestCallLogPermission() {
    return _request(Permission.phone);
  }

  Future<AppPermissionStatus> getPhoneStatePermissionStatus() {
    return _statusFor(Permission.phone);
  }

  Future<AppPermissionStatus> requestPhoneStatePermission() {
    return _request(Permission.phone);
  }

  Future<AppPermissionStatus> getMicrophonePermissionStatus() {
    return _statusFor(Permission.microphone);
  }

  Future<AppPermissionStatus> requestMicrophonePermission() {
    return _request(Permission.microphone);
  }

  Future<bool> openSettings() {
    return openAppSettings();
  }

  Future<AppPermissionStatus> _statusFor(Permission permission) async {
    if (!isAndroid) {
      return AppPermissionStatus.unavailable;
    }
    final status = await permission.status;
    return _map(status);
  }

  Future<AppPermissionStatus> _request(Permission permission) async {
    if (!isAndroid) {
      return AppPermissionStatus.unavailable;
    }
    final status = await permission.request();
    return _map(status);
  }

  AppPermissionStatus _map(PermissionStatus status) {
    if (status.isGranted) {
      return AppPermissionStatus.granted;
    }
    if (status.isPermanentlyDenied) {
      return AppPermissionStatus.permanentlyDenied;
    }
    if (status.isRestricted) {
      return AppPermissionStatus.restricted;
    }
    if (status.isLimited) {
      return AppPermissionStatus.limited;
    }
    return AppPermissionStatus.denied;
  }
}
