import 'package:cybershield_ai/constant/colors/colors.dart';
import 'package:cybershield_ai/core/utils/history_date_utils.dart';
import 'package:cybershield_ai/data/models/device_logs.dart';
import 'package:cybershield_ai/data/models/scan_history_item.dart';
import 'package:cybershield_ai/features/settings/settings_controller.dart';
import 'package:cybershield_ai/features/sms/sms_detection_controller.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class SMSHistoryScreen extends StatefulWidget {
  const SMSHistoryScreen({super.key});

  @override
  State<SMSHistoryScreen> createState() => _SMSHistoryScreenState();
}

class _SMSHistoryScreenState extends State<SMSHistoryScreen> {
  final TextEditingController _manualCheckController = TextEditingController();
  final Set<String> _selectedIds = <String>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<SmsDetectionController>(
        context,
        listen: false,
      ).checkBackendHealth();
      Provider.of<SmsDetectionController>(context, listen: false).loadHistory();
      Provider.of<SmsDetectionController>(
        context,
        listen: false,
      ).ensureSmsPermissionAndLoad(forceRequest: true);
      Provider.of<SettingsController>(context, listen: false).load();
    });
  }

  @override
  void dispose() {
    _manualCheckController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final smsController = Provider.of<SmsDetectionController>(context);
    final settingsController = Provider.of<SettingsController>(context);
    final keyboardInset = MediaQuery.of(context).viewInsets.bottom;
    final inboxCount = smsController.deviceSmsLogs.length;
    final scanCount = smsController.history.length;

    _emitErrorSnackbarIfNeeded(smsController);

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
                  final controller = Provider.of<SmsDetectionController>(
                    context,
                    listen: false,
                  );
                  await controller.loadHistory();
                  await controller.ensureSmsPermissionAndLoad();
                  if (controller.hasSmsPermission) {
                    await controller.loadDeviceSmsLogs();
                  }
                },
                child: CustomScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: _buildHeader(
                        inboxCount: inboxCount,
                        scanCount: scanCount,
                        hasPermission: smsController.hasSmsPermission,
                      ),
                    ),
                    if (!smsController.isBackendHealthy)
                      SliverToBoxAdapter(child: _buildBackendDownBanner()),
                    SliverToBoxAdapter(
                      child: _buildDetectionToggle(settingsController),
                    ),
                    SliverToBoxAdapter(
                      child: _buildSmsPermissionCard(smsController),
                    ),
                    SliverToBoxAdapter(
                      child: _buildManualCheckCard(smsController),
                    ),
                    if (smsController.hasSmsPermission)
                      SliverToBoxAdapter(
                        child: _buildSectionTitle('Device SMS Inbox'),
                      ),
                    if (smsController.hasSmsPermission)
                      _buildDeviceSmsSliver(smsController),
                    if (smsController.latestResult != null)
                      SliverToBoxAdapter(
                        child: _buildLatestResultCard(smsController),
                      ),
                    if (_selectedIds.isNotEmpty)
                      SliverToBoxAdapter(
                        child: _buildBulkActionsBar(smsController),
                      ),
                    SliverToBoxAdapter(
                      child: _buildSectionTitle('Analyzed SMS Results'),
                    ),
                    _buildSMSLogsSliver(smsController),
                    SliverPadding(
                      padding: EdgeInsets.only(
                        bottom: keyboardInset > 0 ? keyboardInset + 24 : 24,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _emitErrorSnackbarIfNeeded(SmsDetectionController controller) {
    final error = controller.errorMessage;
    if (error == null || !mounted) return;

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

  Widget _buildHeader({
    required int inboxCount,
    required int scanCount,
    required bool hasPermission,
  }) {
    final subtitle = hasPermission
        ? '$inboxCount inbox messages • $scanCount analyzed'
        : '$scanCount analyzed messages';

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
                  'SMS History',
                  style: TextStyle(
                    color: AppColors.trustWhite,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.3,
                  ),
                ),
                Text(
                  subtitle,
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
            onPressed: () => Provider.of<SmsDetectionController>(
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
              'Backend is unreachable. Manual checks may fail until connectivity is restored.',
              style: TextStyle(color: AppColors.trustWhite, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetectionToggle(SettingsController settingsController) {
    final isDetectionActive = settingsController.settings.smsDetectionEnabled;

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 20, 20, 0),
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
              color: isDetectionActive
                  ? AppColors.brandCyan.withOpacity(0.1)
                  : AppColors.mutedSteel.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              isDetectionActive ? Icons.shield : Icons.shield_outlined,
              color: isDetectionActive
                  ? AppColors.brandCyan
                  : AppColors.mutedSteel,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SMS Scam Detection',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  isDetectionActive
                      ? 'Active for monitoring'
                      : 'Paused for monitoring',
                  style: TextStyle(
                    color: isDetectionActive
                        ? AppColors.safeGreen
                        : AppColors.mutedSteel,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: isDetectionActive,
            onChanged: (value) => settingsController.setSmsDetection(value),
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
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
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

  Widget _buildSmsPermissionCard(SmsDetectionController smsController) {
    if (!smsController.deviceSmsSupported) {
      return Container(
        margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.warningAmber.withOpacity(0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.warningAmber.withOpacity(0.3)),
        ),
        child: Text(
          'Real SMS inbox access is available on Android devices only.',
          style: TextStyle(color: AppColors.trustWhite.withOpacity(0.9)),
        ),
      );
    }

    if (smsController.hasSmsPermission) {
      return Container(
        margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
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
                'SMS permission granted. Real inbox messages are loaded from this device.',
                style: TextStyle(color: AppColors.trustWhite.withOpacity(0.95)),
              ),
            ),
            IconButton(
              onPressed: () async {
                await Provider.of<SmsDetectionController>(
                  context,
                  listen: false,
                ).loadDeviceSmsLogs();
              },
              icon: const Icon(Icons.refresh, color: AppColors.brandCyan),
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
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
            'SMS permission is required to read real device SMS logs.',
            style: TextStyle(color: AppColors.trustWhite.withOpacity(0.95)),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ElevatedButton.icon(
                onPressed: () async {
                  await Provider.of<SmsDetectionController>(
                    context,
                    listen: false,
                  ).requestSmsPermission();
                },
                icon: const Icon(Icons.lock_open),
                label: const Text('Grant Permission'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.brandCyan,
                  foregroundColor: AppColors.brandNavy,
                ),
              ),
              if (smsController.smsPermissionDeniedForever)
                OutlinedButton.icon(
                  onPressed: () async {
                    await Provider.of<SmsDetectionController>(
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

  Widget _buildDeviceSmsSliver(SmsDetectionController smsController) {
    if (smsController.isLoadingDeviceSms) {
      return const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 20),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (smsController.deviceSmsLogs.isEmpty) {
      return SliverToBoxAdapter(
        child: Container(
          margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.trustWhite.withOpacity(0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.mutedSteel.withOpacity(0.2)),
          ),
          child: Text(
            'No SMS messages found on this device inbox.',
            style: TextStyle(color: AppColors.trustWhite.withOpacity(0.85)),
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate((context, index) {
          final sms = smsController.deviceSmsLogs[index];
          return _buildDeviceSmsCard(smsController, sms);
        }, childCount: smsController.deviceSmsLogs.length),
      ),
    );
  }

  Widget _buildDeviceSmsCard(
    SmsDetectionController controller,
    DeviceSmsLog sms,
  ) {
    final result = controller.resultForDeviceSms(sms.id);
    final isAnalyzing = controller.isAnalyzingDeviceSms(sms.id);
    final isScam =
        result?.label.toLowerCase() == 'spam' ||
        result?.riskLevel.toLowerCase() == 'high';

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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.sms, color: AppColors.brandCyan, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sms.displaySender,
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${formatClockTime(sms.timestamp)} • ${historyDateLabel(sms.timestamp)}',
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
          const SizedBox(height: 10),
          Text(
            sms.messageText,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 13,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: isAnalyzing
                  ? null
                  : () async {
                      await Provider.of<SmsDetectionController>(
                        context,
                        listen: false,
                      ).analyzeDeviceSms(sms);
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
              label: Text(isAnalyzing ? 'Analyzing...' : 'Analyze SMS'),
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
                '${result.label.toUpperCase()} • ${result.probabilityPercent.toStringAsFixed(1)}% • ${result.riskLevel}',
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

  Widget _buildManualCheckCard(SmsDetectionController smsController) {
    final manualResult = smsController.latestManualResult;
    final isManualScam = manualResult != null &&
        (manualResult.label.toLowerCase() == 'spam' ||
            manualResult.riskLevel.toLowerCase() == 'high');

    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.safeGreen.withOpacity(0.12),
            AppColors.safeGreen.withOpacity(0.04),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.safeGreen.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.brandCyan.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.search, color: AppColors.brandCyan, size: 20),
              ),
              const SizedBox(width: 10),
              Text(
                'Type Your Own SMS',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Enter any message manually and analyze it instantly.',
            style: TextStyle(color: AppColors.mutedSteel, fontSize: 12),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _manualCheckController,
            minLines: 5,
            maxLines: 8,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
            decoration: InputDecoration(
              hintText: 'Type or paste SMS text here to analyze...',
              hintStyle: TextStyle(
                color: AppColors.mutedSteel.withOpacity(0.6),
                fontSize: 13,
                fontWeight: FontWeight.w400,
              ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.all(14),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: AppColors.mutedSteel.withOpacity(0.3),
                  width: 1.5,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: AppColors.brandCyan,
                  width: 2,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: smsController.isChecking
                  ? null
                  : () async {
                      await Provider.of<SmsDetectionController>(
                        context,
                        listen: false,
                      ).checkManualSms(_manualCheckController.text);
                      if (!mounted) return;
                      _manualCheckController.clear();
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.brandCyan,
                foregroundColor: AppColors.brandNavy,
                disabledBackgroundColor: AppColors.mutedSteel.withOpacity(0.3),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: smsController.isChecking
                  ? SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.brandNavy,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.security, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'Analyze SMS',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          if (manualResult != null) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isManualScam
                    ? AppColors.threatRed.withOpacity(0.14)
                    : AppColors.safeGreen.withOpacity(0.14),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isManualScam
                      ? AppColors.threatRed.withOpacity(0.35)
                      : AppColors.safeGreen.withOpacity(0.35),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Manual Analysis Result',
                    style: TextStyle(
                      color: AppColors.trustWhite,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Label: ${manualResult.label.toUpperCase()}',
                    style: TextStyle(
                      color: AppColors.trustWhite,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Probability: ${manualResult.probabilityPercent.toStringAsFixed(1)}%',
                    style: TextStyle(color: AppColors.trustWhite, fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Risk Level: ${manualResult.riskLevel}',
                    style: TextStyle(color: AppColors.trustWhite, fontSize: 12),
                  ),
                  if (manualResult.reasonFlags.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Flags: ${manualResult.reasonFlags.join(', ')}',
                      style: TextStyle(color: AppColors.trustWhite, fontSize: 12),
                    ),
                  ],
                  if (manualResult.recommendedAction.trim().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Recommended Action: ${manualResult.recommendedAction}',
                      style: TextStyle(color: AppColors.trustWhite, fontSize: 12),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLatestResultCard(SmsDetectionController smsController) {
    final result = smsController.latestResult!;
    final isSpam = result.label.toLowerCase() == 'spam';

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isSpam
            ? AppColors.threatRed.withOpacity(0.16)
            : AppColors.safeGreen.withOpacity(0.16),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isSpam
              ? AppColors.threatRed.withOpacity(0.35)
              : AppColors.safeGreen.withOpacity(0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isSpam ? 'Potential Scam Detected' : 'Message Looks Safe',
            style: TextStyle(
              color: AppColors.trustWhite,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Probability: ${result.probabilityPercent.toStringAsFixed(1)}%',
            style: TextStyle(color: AppColors.trustWhite, fontSize: 12),
          ),
          if (result.reasonFlags.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Signals: ${result.reasonFlags.join(', ')}',
              style: TextStyle(color: AppColors.trustWhite, fontSize: 12),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            'Risk Level: ${result.riskLevel} • Model: ${result.modelVersion}',
            style: TextStyle(
              color: AppColors.trustWhite.withOpacity(0.9),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBulkActionsBar(SmsDetectionController smsController) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.brandCyan.withOpacity(0.2),
            AppColors.brandCyan.withOpacity(0.12),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.brandCyan.withOpacity(0.3),
          width: 1.5,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.check_circle, color: AppColors.brandCyan, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_selectedIds.length} selected',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () async {
                        final selectedItems = smsController.history
                            .where((item) => _selectedIds.contains(item.id))
                            .toList(growable: false);

                        for (final item in selectedItems) {
                          await Provider.of<SmsDetectionController>(
                            context,
                            listen: false,
                          ).reportSmsItem(item: item);
                        }

                        if (!mounted) return;
                        setState(() => _selectedIds.clear());
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: const Text('Selected SMS items reported.'),
                            backgroundColor: AppColors.safeGreen,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      icon: Icon(Icons.flag_outlined, size: 16),
                      label: Text('Report All'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.warningAmber,
                        side: BorderSide(
                          color: AppColors.warningAmber,
                          width: 1.5,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => setState(() => _selectedIds.clear()),
                      icon: Icon(Icons.close, color: AppColors.mutedSteel),
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.mutedSteel.withOpacity(0.1),
                        padding: const EdgeInsets.all(8),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSMSLogsSliver(SmsDetectionController smsController) {
    if (smsController.isLoadingHistory) {
      return const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 28),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (smsController.history.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.message_outlined,
                color: AppColors.mutedSteel.withOpacity(0.5),
                size: 64,
              ),
              const SizedBox(height: 16),
              Text(
                'No SMS scans yet',
                style: TextStyle(
                  color: AppColors.trustWhite.withOpacity(0.7),
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate((context, index) {
          final item = smsController.history[index];
          final isSelected = _selectedIds.contains(item.id);
          return _buildSMSLogCard(item, isSelected);
        }, childCount: smsController.history.length),
      ),
    );
  }

  Widget _buildSMSLogCard(ScanHistoryItem item, bool isSelected) {
    final isScam =
        item.label.toLowerCase() == 'spam' ||
        item.riskLevel.toLowerCase() == 'high';
    final isReported = item.reportStatus == 'reported';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isSelected
              ? [
                  AppColors.brandCyan.withOpacity(0.2),
                  AppColors.brandCyan.withOpacity(0.1),
                ]
              : (isScam
                    ? [
                        AppColors.threatRed.withOpacity(0.15),
                        AppColors.threatRed.withOpacity(0.05),
                      ]
                    : [
                        AppColors.safeGreen.withOpacity(0.12),
                        AppColors.safeGreen.withOpacity(0.04),
                      ]),
        ),
        borderRadius: BorderRadius.circular(16),
        border: isSelected
            ? Border.all(color: AppColors.brandCyan, width: 2)
            : Border.all(
                color: isScam
                    ? AppColors.threatRed.withOpacity(0.3)
                    : AppColors.safeGreen.withOpacity(0.3),
                width: 1,
              ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              children: [
                Checkbox(
                  value: isSelected,
                  onChanged: (value) {
                    setState(() {
                      if (value == true) {
                        _selectedIds.add(item.id);
                      } else {
                        _selectedIds.remove(item.id);
                      }
                    });
                  },
                  activeColor: AppColors.brandCyan,
                  checkColor: AppColors.brandNavy,
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isScam
                        ? AppColors.threatRed.withOpacity(0.1)
                        : AppColors.safeGreen.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    isScam ? Icons.shield_outlined : Icons.check_circle_outline,
                    color: isScam ? AppColors.threatRed : AppColors.safeGreen,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.sourceNumber == 'manual_input'
                                  ? 'Manual Check'
                                  : item.sourceNumber,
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
                        '${_formatProbabilityPercent(item.probabilityOrScore)}% • ${item.riskLevel}',
                        style: TextStyle(
                          color: AppColors.mutedSteel,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isScam
                    ? AppColors.threatRed.withOpacity(0.05)
                    : AppColors.mutedSteel.withOpacity(0.05),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isScam
                      ? AppColors.threatRed.withOpacity(0.2)
                      : AppColors.mutedSteel.withOpacity(0.15),
                  width: 1,
                ),
              ),
              child: Text(
                item.contentPreview,
                softWrap: true,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  height: 1.4,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.access_time,
                      color: AppColors.mutedSteel,
                      size: 14,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${formatClockTime(item.timestamp)} • ${historyDateLabel(item.timestamp)}',
                        style: TextStyle(
                          color: AppColors.mutedSteel,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    TextButton(
                      onPressed: () => _showFullMessageDialog(item),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.brandCyan,
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        'View Full',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (isReported)
                      Text(
                        'Reported',
                        style: TextStyle(
                          color: AppColors.safeGreen,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      )
                    else
                      OutlinedButton.icon(
                        onPressed: () => _reportSingle(item),
                        icon: Icon(Icons.flag_outlined, size: 14),
                        label: Text('Report'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.warningAmber,
                          side: BorderSide(
                            color: AppColors.warningAmber,
                            width: 1.5,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _reportSingle(ScanHistoryItem item) async {
    final success = await Provider.of<SmsDetectionController>(
      context,
      listen: false,
    ).reportSmsItem(item: item);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Message reported successfully'
              : 'Failed to report message',
        ),
        backgroundColor: success ? AppColors.safeGreen : AppColors.threatRed,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showFullMessageDialog(ScanHistoryItem item) {
    final full = (item.details['raw_text'] as String?) ?? item.contentPreview;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'SMS Details',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: SingleChildScrollView(
          child: Text(
            full,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 14,
              height: 1.5,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close'),
          ),
        ],
      ),
    );
  }

  String _formatProbabilityPercent(double value) {
    if (value.isNaN || value.isInfinite) {
      return '0.0';
    }

    final normalized = value <= 1.0 ? value : value / 100.0;
    final clamped = normalized.clamp(0.0, 1.0).toDouble();
    return (clamped * 100).toStringAsFixed(1);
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
