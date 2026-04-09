import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cybershield_ai/core/config/api_config.dart';
import 'package:cybershield_ai/core/network/api_client.dart';
import 'package:cybershield_ai/data/services/call_action_service.dart';
import 'package:cybershield_ai/data/services/call_detection_service.dart';
import 'package:cybershield_ai/data/services/call_log_service.dart';
import 'package:cybershield_ai/data/services/auth_service.dart';
import 'package:cybershield_ai/data/services/call_monitor_service.dart';
import 'package:cybershield_ai/data/services/dashboard_service.dart';
import 'package:cybershield_ai/data/services/health_service.dart';
import 'package:cybershield_ai/data/services/permission_service.dart';
import 'package:cybershield_ai/data/services/report_service.dart';
import 'package:cybershield_ai/data/services/scan_history_service.dart';
import 'package:cybershield_ai/data/services/settings_service.dart';
import 'package:cybershield_ai/data/services/sms_inbox_source_service.dart';
import 'package:cybershield_ai/data/services/sms_log_service.dart';
import 'package:cybershield_ai/data/services/speech_to_text_transcript_service.dart';
import 'package:cybershield_ai/data/services/sms_detection_service.dart';
import 'package:cybershield_ai/data/services/support_chat_service.dart';
import 'package:cybershield_ai/features/dashboard/dashboard_controller.dart';
import 'package:cybershield_ai/features/calls/call_monitoring_controller.dart';
import 'package:cybershield_ai/features/settings/settings_controller.dart';
import 'package:cybershield_ai/features/sms/sms_detection_controller.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

List<SingleChildWidget> buildAppProviders() {
  final fraudApiClient = ApiClient(baseUrl: ApiConfig.fraudBaseUrl);
  final firestore = FirebaseFirestore.instance;
  final auth = FirebaseAuth.instance;

  return <SingleChildWidget>[
    Provider<ApiClient>.value(value: fraudApiClient),
      Provider<AuthService>(
        create: (_) => AuthService(auth: auth, firestore: firestore),
      ),
    Provider<HealthService>(create: (_) => HealthService(fraudApiClient)),
    Provider<SmsDetectionService>(
      create: (_) => SmsDetectionService(fraudApiClient),
    ),
    Provider<CallDetectionService>(
      create: (_) => CallDetectionService(fraudApiClient),
    ),
    Provider<PermissionService>(create: (_) => PermissionService()),
    Provider<SmsLogService>(create: (_) => AndroidSmsLogService()),
    Provider<CallLogService>(create: (_) => AndroidCallLogService()),
    Provider<CallMonitorService>(create: (_) => AndroidCallMonitorService()),
    Provider<ReportService>(create: (_) => ReportService(fraudApiClient)),
    Provider<ScanHistoryService>(create: (_) => ScanHistoryService(firestore)),
    Provider<SettingsService>(create: (_) => SettingsService(firestore)),
    Provider<SupportChatService>(
      create: (_) => SupportChatService(firestore: firestore),
    ),
    Provider<DashboardService>(
      create: (context) => DashboardService(
        Provider.of<ScanHistoryService>(context, listen: false),
      ),
    ),
    Provider<CallActionService>(create: (_) => UnsupportedCallActionService()),
    Provider<SmsInboxSourceService>(
      create: (_) => DisabledSmsInboxSourceService(),
    ),
    Provider<SpeechToTextTranscriptService>(
      create: (_) => SpeechToTextTranscriptService(),
    ),
    ChangeNotifierProvider<SettingsController>(
      create: (context) {
        final controller = SettingsController(
          settingsService: Provider.of<SettingsService>(context, listen: false),
          auth: auth,
        );
        Future.microtask(controller.load);
        return controller;
      },
    ),
    ChangeNotifierProvider<SmsDetectionController>(
      create: (context) {
        final controller = SmsDetectionController(
          smsDetectionService: Provider.of<SmsDetectionService>(
            context,
            listen: false,
          ),
          healthService: Provider.of<HealthService>(context, listen: false),
          historyService: Provider.of<ScanHistoryService>(
            context,
            listen: false,
          ),
          reportService: Provider.of<ReportService>(context, listen: false),
          smsInboxSourceService: Provider.of<SmsInboxSourceService>(
            context,
            listen: false,
          ),
          permissionService: Provider.of<PermissionService>(
            context,
            listen: false,
          ),
          smsLogService: Provider.of<SmsLogService>(context, listen: false),
          auth: auth,
        );
        Future.microtask(controller.checkBackendHealth);
        Future.microtask(controller.loadHistory);
        return controller;
      },
    ),
    ChangeNotifierProvider<CallMonitoringController>(
      create: (context) {
        final controller = CallMonitoringController(
          callDetectionService: Provider.of<CallDetectionService>(
            context,
            listen: false,
          ),
          healthService: Provider.of<HealthService>(context, listen: false),
          historyService: Provider.of<ScanHistoryService>(
            context,
            listen: false,
          ),
          reportService: Provider.of<ReportService>(context, listen: false),
          liveTranscriptSource: Provider.of<SpeechToTextTranscriptService>(
            context,
            listen: false,
          ),
          permissionService: Provider.of<PermissionService>(
            context,
            listen: false,
          ),
          callLogService: Provider.of<CallLogService>(context, listen: false),
          callMonitorService: Provider.of<CallMonitorService>(
            context,
            listen: false,
          ),
          callActionService: Provider.of<CallActionService>(
            context,
            listen: false,
          ),
          auth: auth,
        );
        Future.microtask(controller.checkBackendHealth);
        Future.microtask(controller.loadHistory);
        return controller;
      },
    ),
    ChangeNotifierProvider<DashboardController>(
      create: (context) {
        final controller = DashboardController(
          dashboardService: Provider.of<DashboardService>(
            context,
            listen: false,
          ),
          auth: auth,
        );
        Future.microtask(controller.load);
        return controller;
      },
    ),
  ];
}
