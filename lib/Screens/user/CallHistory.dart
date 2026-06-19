import 'package:cybershield_ai/core/network/api_exception.dart';
import 'package:cybershield_ai/constant/colors/colors.dart';
import 'package:cybershield_ai/core/utils/history_date_utils.dart';
import 'package:cybershield_ai/data/models/device_logs.dart';
import 'package:cybershield_ai/data/models/scan_history_item.dart';
import 'package:cybershield_ai/data/services/file_upload_service.dart';
import 'package:cybershield_ai/data/services/transcript_file_service.dart';
import 'package:cybershield_ai/features/calls/call_monitoring_controller.dart';
import 'package:cybershield_ai/features/settings/settings_controller.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class CallHistoryScreen extends StatefulWidget {
  const CallHistoryScreen({super.key});

  @override
  State<CallHistoryScreen> createState() => _CallHistoryScreenState();
}

class _CallHistoryScreenState extends State<CallHistoryScreen> {
  String _selectedDateFilter = 'All Time';
  String _selectedScamFilter = 'All Calls';
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _chunkController = TextEditingController();
  final Map<String, TextEditingController> _transcriptControllers =
      <String, TextEditingController>{};
  bool _warningDialogOpen = false;
  bool _transcriptDialogOpen = false;
  String? _lastHandledError;
  CallMonitoringController? _boundController;
  final FileUploadService _fileUploadService = LocalFileUploadService();
  final TranscriptFileService _transcriptFileService = TranscriptFileService();
  PickedTranscriptFile? _selectedAudioTranscriptFile;
  String? _selectedAudioTranscriptName;
  bool _isSelectingAudioFile = false;
  bool _isTranscribingAudio = false;
  bool _isLoadingTextTranscript = false;
  bool _isAnalyzingTranscript = false;

  TextEditingController getController(String callId) {
    return _transcriptControllers.putIfAbsent(
      callId,
      () => TextEditingController(),
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<CallMonitoringController>(
        context,
        listen: false,
      ).checkBackendHealth();
      Provider.of<CallMonitoringController>(
        context,
        listen: false,
      ).loadHistory();
      Provider.of<CallMonitoringController>(
        context,
        listen: false,
      ).ensureCallPermissionsAndLoad(forceRequest: true);
      Provider.of<SettingsController>(context, listen: false).load();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = Provider.of<CallMonitoringController>(
      context,
      listen: false,
    );
    if (!identical(_boundController, controller)) {
      _boundController?.removeListener(_onControllerUpdated);
      _boundController = controller;
      _boundController?.addListener(_onControllerUpdated);
      _onControllerUpdated();
    }
  }

  @override
  void dispose() {
    _boundController?.removeListener(_onControllerUpdated);
    _phoneController.dispose();
    _chunkController.dispose();
    for (final controller in _transcriptControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final callController = Provider.of<CallMonitoringController>(context);
    final settingsController = Provider.of<SettingsController>(context);
    final keyboardInset = MediaQuery.of(context).viewInsets.bottom;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: AppColors.brandNavy,
      body: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _CircuitPainter(
                color: AppColors.brandCyan.withOpacity(0.06),
              ),
            ),
          ),
          SafeArea(
            child: GestureDetector(
              onTap: () => FocusScope.of(context).unfocus(),
              child: RefreshIndicator(
                onRefresh: () async {
                  final controller = Provider.of<CallMonitoringController>(
                    context,
                    listen: false,
                  );
                  await controller.loadHistory();
                  await controller.ensureCallPermissionsAndLoad();
                  if (controller.hasCallLogPermission) {
                    await controller.loadDeviceCallLogs();
                  }
                },
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeader(
                        callController.hasCallLogPermission
                            ? callController.deviceCallLogs.length
                            : _filteredLogs(callController.history).length,
                      ),
                      if (!callController.isBackendHealthy)
                        _buildBackendDownBanner(),
                      _buildDetectionToggle(settingsController),
                      _buildCallPermissionCard(callController),
                      _buildTranscriptMonitorCard(callController),
                      if (callController.hasCallLogPermission)
                        _buildSectionTitle('Device Call Logs'),
                      if (callController.hasCallLogPermission)
                        _buildDeviceCallLogsSection(callController),
                      _buildSectionTitle('Analyzed Call Results'),
                      _buildFilters(),
                      _buildCallLogsSection(callController),
                      SizedBox(
                        height: keyboardInset > 0 ? keyboardInset + 24 : 24,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _onControllerUpdated() {
    final controller = _boundController;
    if (!mounted || controller == null) {
      return;
    }
    _emitErrorSnackbarIfNeeded(controller);
    _showWarningIfNeeded(controller);
  }

  void _emitErrorSnackbarIfNeeded(CallMonitoringController controller) {
    final error = controller.errorMessage;
    if (!mounted) {
      return;
    }
    if (error == null) {
      _lastHandledError = null;
      return;
    }
    if (_lastHandledError == error) {
      return;
    }
    _lastHandledError = error;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
          backgroundColor: AppColors.threatRed,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
      controller.clearError();
    });
  }

  void _showWarningIfNeeded(CallMonitoringController controller) {
    if (!controller.warningVisible ||
        _warningDialogOpen ||
        _transcriptDialogOpen ||
        !mounted) {
      return;
    }
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) {
      return;
    }

    _warningDialogOpen = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        _warningDialogOpen = false;
        return;
      }
      final latest = controller.latestChunkResult;
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: const [
              Icon(Icons.warning_amber_rounded, color: AppColors.warningAmber),
              SizedBox(width: 8),
              Text('Scam Risk Warning'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Potential scam behavior detected in this call.',
                style: TextStyle(color: AppColors.textPrimary),
              ),
              const SizedBox(height: 10),
              if (latest != null)
                Text(
                  'Signals: ${latest.signals.join(', ')}',
                  style: TextStyle(color: AppColors.mutedSteel, fontSize: 12),
                ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                Provider.of<CallMonitoringController>(
                  context,
                  listen: false,
                ).dismissWarning();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.brandCyan,
                foregroundColor: AppColors.brandNavy,
              ),
              child: const Text('Continue'),
            ),
          ],
        ),
      ).whenComplete(() {
        _warningDialogOpen = false;
      });
    });
  }

  Future<void> _uploadAudioTranscript() async {
    if (_isSelectingAudioFile ||
        _isTranscribingAudio ||
        _isAnalyzingTranscript) {
      return;
    }

    setState(() {
      _isSelectingAudioFile = true;
    });

    try {
      final selectedFile = await _fileUploadService.pickAudioFile();
      if (!mounted) {
        return;
      }

      if (selectedFile == null) {
        return;
      }

      if (!selectedFile.hasReadableContent) {
        _showUploadMessage('Invalid audio file. Could not read selected file.');
        return;
      }

      setState(() {
        _selectedAudioTranscriptFile = selectedFile;
        _selectedAudioTranscriptName = selectedFile.name;
      });

      _showUploadMessage(
        'Audio file selected. Tap Analyze to transcribe and analyze.',
        backgroundColor: AppColors.safeGreen,
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      _showUploadMessage('Failed to select the audio file.');
    } finally {
      if (mounted) {
        setState(() {
          _isSelectingAudioFile = false;
        });
      }
    }
  }

  Future<void> _uploadTextTranscript() async {
    final selectedFile = await _fileUploadService.pickTextFile();
    if (selectedFile == null) {
      return;
    }

    if (!selectedFile.hasReadableContent) {
      _showUploadMessage('Could not read the selected text file.');
      return;
    }

    setState(() {
      _isLoadingTextTranscript = true;
    });

    try {
      final transcript = await _transcriptFileService.readTextContent(
        selectedFile,
      );
      if (!mounted) {
        return;
      }

      if (transcript.isEmpty) {
        _showUploadMessage('The selected text file is empty.');
        return;
      }

      _setTranscriptInputText(transcript);
      setState(() {
        _selectedAudioTranscriptFile = null;
        _selectedAudioTranscriptName = null;
      });
      _showUploadMessage(
        'Text transcript loaded locally. Tap Analyze when ready.',
        backgroundColor: AppColors.safeGreen,
      );
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      _showUploadMessage('Text file read failed: ${error.message}');
    } catch (_) {
      if (!mounted) {
        return;
      }
      _showUploadMessage('Text file read failed.');
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingTextTranscript = false;
        });
      }
    }
  }

  Future<void> _analyzeTranscript() async {
    if (_isAnalyzingTranscript ||
        _isTranscribingAudio ||
        _isSelectingAudioFile ||
        _isLoadingTextTranscript) {
      return;
    }

    final callController = Provider.of<CallMonitoringController>(
      context,
      listen: false,
    );

    String transcript = _chunkController.text.trim();

    if (transcript.isEmpty && _selectedAudioTranscriptFile != null) {
      setState(() {
        _isTranscribingAudio = true;
      });

      try {
        transcript = await callController.transcribeAudio(
          _selectedAudioTranscriptFile!,
        );
      } on ApiException catch (error) {
        if (!mounted) {
          return;
        }
        _showUploadMessage('Transcription failed: ${error.message}');
        return;
      } catch (_) {
        if (!mounted) {
          return;
        }
        _showUploadMessage('Transcription failed.');
        return;
      } finally {
        if (mounted) {
          setState(() {
            _isTranscribingAudio = false;
          });
        }
      }

      if (!mounted) {
        return;
      }

      final normalizedTranscript = transcript.trim();
      if (normalizedTranscript.isEmpty) {
        _showUploadMessage('Transcription failed: no transcript text returned.');
        return;
      }

      transcript = normalizedTranscript;
      _setTranscriptInputText(transcript);
      setState(() {
        _selectedAudioTranscriptFile = null;
        _selectedAudioTranscriptName = null;
      });
    }

    if (transcript.trim().isEmpty) {
      _showUploadMessage(
        'Please enter transcript text, upload a text file, or upload an audio file first.',
        backgroundColor: AppColors.warningAmber,
      );
      return;
    }

    setState(() {
      _isAnalyzingTranscript = true;
    });

    try {
      await callController.startSession(phoneNumber: _phoneController.text);
      await callController.processManualChunk(transcript);
    } finally {
      if (mounted) {
        setState(() {
          _isAnalyzingTranscript = false;
        });
      }
    }
  }

  void _setTranscriptInputText(String transcript) {
    _chunkController
      ..text = transcript
      ..selection = TextSelection.collapsed(offset: transcript.length);
  }

  void _showUploadMessage(
    String message, {
    Color backgroundColor = AppColors.threatRed,
  }) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: backgroundColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _buildHeader(int count) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.brandNavy,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () {
              final navigator = Navigator.of(context);
              if (navigator.canPop()) {
                navigator.pop();
              }
            },
            icon: const Icon(
              Icons.arrow_back_ios_new,
              color: AppColors.trustWhite,
              size: 20,
            ),
            style: IconButton.styleFrom(
              backgroundColor: AppColors.trustWhite.withOpacity(0.1),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.brandCyan.withOpacity(0.4),
                  blurRadius: 20,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: ClipOval(
              child: Image.asset(
                'assets/Logos/logo.png',
                width: 36,
                height: 36,
                fit: BoxFit.contain,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Call History',
                  style: TextStyle(
                    color: AppColors.trustWhite,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.3,
                  ),
                ),
                Text(
                  '$count calls',
                  style: TextStyle(
                    color: AppColors.trustWhite.withOpacity(0.7),
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => Provider.of<CallMonitoringController>(
              context,
              listen: false,
            ).loadHistory(),
            icon: const Icon(Icons.refresh, color: AppColors.brandCyan),
          ),
        ],
      ),
    );
  }

  Widget _buildBackendDownBanner() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.warningAmber.withOpacity(0.2),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.warningAmber.withOpacity(0.4)),
      ),
      child: Row(
        children: const [
          Icon(Icons.wifi_off, color: AppColors.warningAmber, size: 18),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Backend is unreachable. Call risk analysis may fail until connectivity is restored.',
              style: TextStyle(color: AppColors.trustWhite, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetectionToggle(SettingsController settingsController) {
    final active = settingsController.settings.callDetectionEnabled;

    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.brandCyan.withOpacity(0.15),
            AppColors.brandCyan.withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.brandCyan.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: active
                  ? AppColors.brandCyan.withOpacity(0.1)
                  : AppColors.mutedSteel.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              active ? Icons.shield : Icons.shield_outlined,
              color: active ? AppColors.brandCyan : AppColors.mutedSteel,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Scam Detection',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  active ? 'Active & Monitoring' : 'Paused',
                  style: TextStyle(
                    color: active ? AppColors.safeGreen : AppColors.mutedSteel,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: active,
            onChanged: (value) => settingsController.setCallDetection(value),
            activeThumbColor: AppColors.brandCyan,
            activeTrackColor: AppColors.brandCyan.withOpacity(0.3),
            inactiveThumbColor: AppColors.mutedSteel,
            inactiveTrackColor: AppColors.mutedSteel.withOpacity(0.3),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
      child: Text(
        title,
        style: TextStyle(
          color: AppColors.trustWhite,
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildCallPermissionCard(CallMonitoringController controller) {
    if (!controller.deviceCallLogsSupported) {
      return Container(
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.warningAmber.withOpacity(0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.warningAmber.withOpacity(0.3)),
        ),
        child: Text(
          'Real call log access is available on Android devices only.',
          style: TextStyle(color: AppColors.trustWhite.withOpacity(0.9)),
        ),
      );
    }

    if (controller.hasCallLogPermission) {
      return Container(
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.safeGreen.withOpacity(0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.safeGreen.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.check_circle, color: AppColors.safeGreen),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Phone permission granted. Real call logs are loaded from this device.',
                style: TextStyle(color: AppColors.trustWhite.withOpacity(0.95)),
              ),
            ),
            IconButton(
              onPressed: () async {
                await Provider.of<CallMonitoringController>(
                  context,
                  listen: false,
                ).loadDeviceCallLogs();
              },
              icon: const Icon(Icons.refresh, color: AppColors.brandCyan),
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.threatRed.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.threatRed.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Phone permission is required to read real call logs and monitor call state.',
            style: TextStyle(color: AppColors.trustWhite.withOpacity(0.95)),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ElevatedButton.icon(
                onPressed: () async {
                  await Provider.of<CallMonitoringController>(
                    context,
                    listen: false,
                  ).requestCallPermissions();
                },
                icon: const Icon(Icons.lock_open),
                label: const Text('Grant Permission'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.brandCyan,
                  foregroundColor: AppColors.brandNavy,
                ),
              ),
              if (controller.phonePermissionDeniedForever)
                OutlinedButton.icon(
                  onPressed: () async {
                    await Provider.of<CallMonitoringController>(
                      context,
                      listen: false,
                    ).openPermissionSettings();
                  },
                  icon: const Icon(Icons.settings),
                  label: const Text('Open Settings'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.warningAmber,
                    side: BorderSide(color: AppColors.warningAmber),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDeviceCallLogsSection(CallMonitoringController controller) {
    if (controller.isLoadingDeviceCallLogs) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (controller.deviceCallLogs.isEmpty) {
      return Container(
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.trustWhite.withOpacity(0.06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.mutedSteel.withOpacity(0.2)),
        ),
        child: Text(
          'No call logs found on this device.',
          style: TextStyle(color: AppColors.trustWhite.withOpacity(0.85)),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
      child: Column(
        children: controller.deviceCallLogs
            .map((entry) => _buildDeviceCallCard(controller, entry))
            .toList(growable: false),
      ),
    );
  }

  Widget _buildDeviceCallCard(
    CallMonitoringController controller,
    DeviceCallLogEntry entry,
  ) {
    final isAnalyzing = controller.isAnalyzingDeviceCall(entry.id);
    final result = controller.resultForDeviceCall(entry.id);
    final isScam =
        result != null && _isScamLike(result.label, result.riskLevel);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.brandCyan.withOpacity(0.11),
            AppColors.brandCyan.withOpacity(0.04),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.brandCyan.withOpacity(0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.call, color: AppColors.brandCyan, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.displayCaller,
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      entry.phoneNumber,
                      style: TextStyle(
                        color: AppColors.mutedSteel,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 4,
            children: [
              _buildCallDetail(icon: Icons.call_received, text: entry.callType),
              _buildCallDetail(
                icon: Icons.timer_outlined,
                text: _formatDuration(entry.durationSeconds),
              ),
              _buildCallDetail(
                icon: Icons.access_time,
                text:
                    '${formatClockTime(entry.timestamp)} • ${historyDateLabel(entry.timestamp)}',
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: isAnalyzing
                  ? null
                  : () async {
                      String? transcript = entry.transcriptText;
                      if ((transcript ?? '').trim().isEmpty) {
                        transcript = await _showTranscriptInputDialog(entry.id);
                      }
                      if (!mounted) {
                        return;
                      }
                      if (transcript == null || transcript.trim().isEmpty) {
                        return;
                      }
                      await Future<void>.delayed(Duration.zero);
                      if (!mounted) {
                        return;
                      }
                      await Provider.of<CallMonitoringController>(
                        context,
                        listen: false,
                      ).analyzeDeviceCallEntry(
                        entry,
                        transcriptText: transcript,
                      );
                    },
              icon: isAnalyzing
                  ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.brandNavy,
                      ),
                    )
                  : const Icon(Icons.analytics_outlined),
              label: Text(
                isAnalyzing ? 'Analyzing...' : 'Analyze Call With Transcript',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.brandCyan,
                foregroundColor: AppColors.brandNavy,
              ),
            ),
          ),
          if (result != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isScam
                    ? AppColors.threatRed.withOpacity(0.14)
                    : AppColors.safeGreen.withOpacity(0.14),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isScam
                      ? AppColors.threatRed.withOpacity(0.35)
                      : AppColors.safeGreen.withOpacity(0.35),
                ),
              ),
              child: Text(
                '${_displayLiveResultLabel(result.label, result.warning)} • ${result.probabilityPercent.toStringAsFixed(1)}% • ${result.riskLevel}',
                style: TextStyle(
                  color: AppColors.trustWhite,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<String?> _showTranscriptInputDialog(String callId) async {
    if (_transcriptDialogOpen) {
      return null;
    }
    _transcriptDialogOpen = true;
    final controller = getController(callId);
    try {
      final value = await showDialog<String>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            title: Text('Transcript Required'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Real carrier audio cannot be captured directly on many Android devices. Add transcript text to analyze this call.',
                    style: TextStyle(fontSize: 12, color: AppColors.mutedSteel),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: getController(callId),
                    minLines: 4,
                    maxLines: 8,
                    decoration: InputDecoration(
                      hintText: 'Paste or type call transcript text',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  FocusScope.of(dialogContext).unfocus();
                  Navigator.of(dialogContext).pop();
                },
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  FocusScope.of(dialogContext).unfocus();
                  Navigator.of(dialogContext).pop(controller.text.trim());
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.brandCyan,
                  foregroundColor: AppColors.brandNavy,
                ),
                child: const Text('Analyze'),
              ),
            ],
          );
        },
      );
      final trimmed = value?.trim();
      if (trimmed == null || trimmed.isEmpty) {
        return null;
      }
      return trimmed;
    } finally {
      _transcriptDialogOpen = false;
    }
  }

  String _formatDuration(int seconds) {
    if (seconds <= 0) {
      return '0s';
    }

    final mins = seconds ~/ 60;
    final secs = seconds % 60;
    if (mins == 0) {
      return '${secs}s';
    }
    return '${mins}m ${secs}s';
  }

  Widget _buildTranscriptMonitorCard(CallMonitoringController controller) {
    final latest = controller.latestChunkResult;
    final busy =
        _isSelectingAudioFile ||
        _isTranscribingAudio ||
        _isLoadingTextTranscript ||
        _isAnalyzingTranscript;

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.safeGreen.withOpacity(0.12),
            AppColors.safeGreen.withOpacity(0.04),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.safeGreen.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Transcript Monitoring (Chunk-based)',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Mode: ${controller.activeTranscriptMode == 'none' ? 'Idle' : controller.activeTranscriptMode}',
            style: TextStyle(color: AppColors.mutedSteel, fontSize: 12),
          ),
          const SizedBox(height: 6),
          Text(
            'Live call state: ${controller.liveCallStateLabel}${controller.activeCallNumber == null ? '' : ' (${controller.activeCallNumber})'}',
            style: TextStyle(color: AppColors.mutedSteel, fontSize: 12),
          ),
          const SizedBox(height: 8),
          Text(
            'Add transcript text manually or upload a local audio/text file to analyze with the same fraud backend flow.',
            style: TextStyle(color: AppColors.mutedSteel, fontSize: 11),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _phoneController,
            decoration: InputDecoration(
              hintText: 'Phone number (optional)',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _chunkController,
            minLines: 5,
            maxLines: 8,
            decoration: InputDecoration(
              hintText:
                  'Enter transcript text (or load from file), then analyze',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.trustWhite.withOpacity(0.06),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.mutedSteel.withOpacity(0.22)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Upload Transcript Input',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Files are used temporarily for transcript extraction and are not stored in Firebase or the fraud backend.',
                  style: TextStyle(color: AppColors.mutedSteel, fontSize: 11),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: busy ? null : _uploadAudioTranscript,
                    icon: _isSelectingAudioFile
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.brandCyan,
                            ),
                          )
                        : const Icon(Icons.audio_file_outlined),
                    label: Text(
                      _isSelectingAudioFile ? 'Selecting Audio...' : 'Upload Audio',
                    ),
                  ),
                ),
                if (_selectedAudioTranscriptName != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Selected audio: $_selectedAudioTranscriptName',
                    style: TextStyle(color: AppColors.brandCyan, fontSize: 11),
                  ),
                ],
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: busy ? null : _uploadTextTranscript,
                    icon: _isLoadingTextTranscript
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.brandCyan,
                            ),
                          )
                        : const Icon(Icons.description_outlined),
                    label: Text(
                      _isLoadingTextTranscript
                          ? 'Reading Text File...'
                          : 'Upload Text File',
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: busy ? null : _analyzeTranscript,
              icon: _isTranscribingAudio || _isAnalyzingTranscript
                  ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.brandNavy,
                      ),
                    )
                  : const Icon(Icons.send),
              label: Text(
                _isTranscribingAudio
                    ? 'Transcribing Audio...'
                    : _isAnalyzingTranscript
                    ? 'Analyzing Transcript...'
                    : 'Analyze',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.brandCyan,
                foregroundColor: AppColors.brandNavy,
              ),
            ),
          ),
          if (_isTranscribingAudio || _isAnalyzingTranscript) ...[
            const SizedBox(height: 6),
            Text(
              _isTranscribingAudio
                  ? 'Transcribing audio through fraud backend...'
                  : 'Analyzing transcript through fraud backend...',
              style: TextStyle(color: AppColors.mutedSteel, fontSize: 11),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            controller.isCallStateMonitoring
                ? 'Call state listener active. If a call becomes active while this screen is open, monitoring mode is surfaced here.'
                : 'Call state monitoring is unavailable until phone permissions are granted.',
            style: TextStyle(color: AppColors.mutedSteel, fontSize: 11),
          ),
          if (latest != null) ...[
            const SizedBox(height: 10),
            Text(
              'Chunk Risk: ${latest.chunkRiskPercent.toStringAsFixed(1)}% • Overall Risk: ${latest.probabilityPercent.toStringAsFixed(1)}%',
              style: TextStyle(color: AppColors.textPrimary, fontSize: 12),
            ),
            const SizedBox(height: 4),
            Text(
              'Risk Level: ${latest.riskLevel} • ${_displayLiveResultLabel(latest.label, latest.warning)}',
              style: TextStyle(color: AppColors.textPrimary, fontSize: 12),
            ),
            const SizedBox(height: 4),
            Text(
              'Signals: ${latest.signals.join(', ')}',
              style: TextStyle(color: AppColors.mutedSteel, fontSize: 12),
            ),
          ],
          if (controller.isMonitoring) ...[
            const SizedBox(height: 8),
            Text(
              'Monitoring active (Call ID: ${controller.callId})',
              style: TextStyle(color: AppColors.safeGreen, fontSize: 12),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            'Fallback flows: post-call transcript input, manual transcript entry, and local audio/text uploads.',
            style: TextStyle(color: AppColors.mutedSteel, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Filter By',
            style: TextStyle(
              color: AppColors.trustWhite,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFilterChip(
                  label: 'All Time',
                  isSelected: _selectedDateFilter == 'All Time',
                  onTap: () => setState(() => _selectedDateFilter = 'All Time'),
                ),
                const SizedBox(width: 10),
                _buildFilterChip(
                  label: 'Today',
                  isSelected: _selectedDateFilter == 'Today',
                  onTap: () => setState(() => _selectedDateFilter = 'Today'),
                ),
                const SizedBox(width: 10),
                _buildFilterChip(
                  label: 'Yesterday',
                  isSelected: _selectedDateFilter == 'Yesterday',
                  onTap: () =>
                      setState(() => _selectedDateFilter = 'Yesterday'),
                ),
                const SizedBox(width: 20),
                Container(
                  width: 1,
                  height: 30,
                  color: AppColors.mutedSteel.withOpacity(0.3),
                ),
                const SizedBox(width: 20),
                _buildFilterChip(
                  label: 'All Calls',
                  isSelected: _selectedScamFilter == 'All Calls',
                  onTap: () =>
                      setState(() => _selectedScamFilter = 'All Calls'),
                ),
                const SizedBox(width: 10),
                _buildFilterChip(
                  label: 'Scam Only',
                  isSelected: _selectedScamFilter == 'Scam Only',
                  onTap: () =>
                      setState(() => _selectedScamFilter = 'Scam Only'),
                  icon: Icons.warning_outlined,
                ),
                const SizedBox(width: 10),
                _buildFilterChip(
                  label: 'Safe Only',
                  isSelected: _selectedScamFilter == 'Safe Only',
                  onTap: () =>
                      setState(() => _selectedScamFilter = 'Safe Only'),
                  icon: Icons.check_circle_outline,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    IconData? icon,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.brandCyan,
                    AppColors.brandCyan.withOpacity(0.9),
                  ],
                )
              : LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.trustWhite.withOpacity(0.15),
                    AppColors.trustWhite.withOpacity(0.08),
                  ],
                ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? AppColors.brandCyan
                : AppColors.mutedSteel.withOpacity(0.3),
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 16,
                color: isSelected ? AppColors.brandNavy : AppColors.mutedSteel,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                color: isSelected ? AppColors.brandNavy : AppColors.mutedSteel,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCallLogsSection(CallMonitoringController controller) {
    if (controller.isLoadingHistory) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 28),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final logs = _filteredLogs(controller.history);
    if (logs.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.phone_disabled_outlined,
              color: AppColors.mutedSteel.withOpacity(0.5),
              size: 64,
            ),
            const SizedBox(height: 16),
            Text(
              'No analyzed call scans yet',
              style: TextStyle(
                color: AppColors.trustWhite.withOpacity(0.7),
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
      child: Column(
        children: logs
            .map((callItem) => _buildCallLogCard(callItem))
            .toList(growable: false),
      ),
    );
  }

  List<ScanHistoryItem> _filteredLogs(List<ScanHistoryItem> source) {
    return source
        .where((item) {
          final isScam = _isScamLike(item.label, item.riskLevel);

          if (_selectedScamFilter == 'Scam Only' && !isScam) return false;
          if (_selectedScamFilter == 'Safe Only' && isScam) return false;

          final dateLabel = historyDateLabel(item.timestamp);
          if (_selectedDateFilter == 'Today' && dateLabel != 'Today') {
            return false;
          }
          if (_selectedDateFilter == 'Yesterday' && dateLabel != 'Yesterday') {
            return false;
          }

          return true;
        })
        .toList(growable: false);
  }

  Widget _buildCallLogCard(ScanHistoryItem call) {
    final isScam = _isScamLike(call.label, call.riskLevel);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isScam
              ? [
                  AppColors.threatRed.withOpacity(0.15),
                  AppColors.threatRed.withOpacity(0.05),
                ]
              : [
                  AppColors.safeGreen.withOpacity(0.12),
                  AppColors.safeGreen.withOpacity(0.04),
                ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isScam
              ? AppColors.threatRed.withOpacity(0.3)
              : AppColors.safeGreen.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isScam
                      ? AppColors.threatRed.withOpacity(0.1)
                      : AppColors.safeGreen.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isScam ? Icons.warning_outlined : Icons.check_circle_outline,
                  color: isScam ? AppColors.threatRed : AppColors.safeGreen,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            call.sourceNumber,
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        if (isScam)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.threatRed.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'SCAM',
                              style: TextStyle(
                                color: AppColors.threatRed,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Risk: ${_formatProbabilityPercent(call.probabilityOrScore)}% • ${call.riskLevel}',
                      style: TextStyle(
                        color: AppColors.mutedSteel,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            call.contentPreview,
            style: TextStyle(color: AppColors.textPrimary, fontSize: 13),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildCallDetail(
                icon: Icons.access_time,
                text: formatClockTime(call.timestamp),
              ),
              const SizedBox(width: 16),
              _buildCallDetail(
                icon: Icons.calendar_today,
                text: historyDateLabel(call.timestamp),
              ),
            ],
          ),
          if (call.flags.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'Signals: ${call.flags.join(', ')}',
              style: TextStyle(color: AppColors.mutedSteel, fontSize: 12),
            ),
          ],
          if (isScam) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: call.reportStatus == 'reported'
                    ? null
                    : () async {
                        final success =
                            await Provider.of<CallMonitoringController>(
                              context,
                              listen: false,
                            ).reportCallItem(item: call);
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              success
                                  ? 'Call reported successfully'
                                  : 'Failed to report call',
                            ),
                            backgroundColor: success
                                ? AppColors.safeGreen
                                : AppColors.threatRed,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                icon: Icon(Icons.flag_outlined, size: 16),
                label: Text(
                  call.reportStatus == 'reported'
                      ? 'Already Reported'
                      : 'Report this call',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.warningAmber,
                  side: BorderSide(color: AppColors.warningAmber, width: 1.5),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  bool _isScamLike(String label, String riskLevel) {
    final labelLower = label.toLowerCase();
    final riskLower = riskLevel.toLowerCase();
    return riskLower == 'high' ||
        labelLower.contains('scam') ||
        labelLower.contains('spam') ||
        labelLower.contains('fraud');
  }

  String _displayLiveResultLabel(String label, bool warning) {
    final normalized = label.trim();
    if (normalized.isNotEmpty) {
      return normalized.toUpperCase();
    }
    return warning ? 'SCAM' : 'SAFE';
  }

  String _formatProbabilityPercent(double value) {
    double normalized = value;
    if (normalized.isNaN || normalized.isInfinite || normalized < 0) {
      normalized = 0.0;
    } else if (normalized > 1.0 && normalized <= 100.0) {
      normalized = normalized / 100.0;
    } else if (normalized > 100.0) {
      normalized = 1.0;
    }
    return (normalized * 100).toStringAsFixed(1);
  }

  Widget _buildCallDetail({required IconData icon, required String text}) {
    return Row(
      children: [
        Icon(icon, color: AppColors.mutedSteel, size: 14),
        const SizedBox(width: 4),
        Text(
          text,
          style: TextStyle(
            color: AppColors.mutedSteel,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _CircuitPainter extends CustomPainter {
  final Color color;

  _CircuitPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    final random = DateTime.now().millisecondsSinceEpoch;
    for (var i = 0; i < 30; i++) {
      final x = (random * i * 13) % size.width;
      final y = (random * i * 17) % size.height;
      final endX = x + ((random * i * 7) % 60) - 30;
      final endY = y + ((random * i * 11) % 60) - 30;

      canvas.drawLine(Offset(x, y), Offset(endX, endY), paint);
      canvas.drawCircle(Offset(x, y), 2, paint..style = PaintingStyle.fill);
      paint.style = PaintingStyle.stroke;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
