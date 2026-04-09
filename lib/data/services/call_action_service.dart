class CallActionResult {
  CallActionResult({
    required this.success,
    required this.supported,
    required this.message,
  });

  final bool success;
  final bool supported;
  final String message;
}

abstract class CallActionService {
  bool get canEndCall;
  bool get canBlockNumber;

  Future<CallActionResult> endCall();
  Future<CallActionResult> blockNumber(String phoneNumber);
}

class UnsupportedCallActionService implements CallActionService {
  @override
  bool get canBlockNumber => false;

  @override
  bool get canEndCall => false;

  @override
  Future<CallActionResult> blockNumber(String phoneNumber) async {
    return CallActionResult(
      success: false,
      supported: false,
      message: 'Blocking numbers is not supported on this platform build yet.',
    );
  }

  @override
  Future<CallActionResult> endCall() async {
    return CallActionResult(
      success: false,
      supported: false,
      message:
          'Ending active calls is not supported on this platform build yet.',
    );
  }
}
