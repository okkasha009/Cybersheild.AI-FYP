import 'package:cybershield_ai/Screens/Admin/screens/admin_records_screen_base.dart';
import 'package:cybershield_ai/data/services/admin_service.dart';
import 'package:cybershield_ai/data/services/report_export_service.dart';
import 'package:flutter/material.dart';

class AdminSmsScreen extends StatelessWidget {
  AdminSmsScreen({
    super.key,
    required this.records,
    required this.onRefresh,
  });

  final ReportExportService _reportExportService = ReportExportService();

  final List<AdminScanRecord> records;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return AdminRecordsScreenBase(
      title: 'SMS Records',
      subtitle: 'All SMS scan records from users/{uid}/sms_scans.',
      searchHint: 'Search SMS by user, email, label, risk, or message',
      contentLabel: 'Message Text',
      records: records,
      onRefresh: onRefresh,
      showFlags: false,
      onExportPdf: (visibleRecords) {
        return _reportExportService.exportAdminRecordsPdf(
          context: context,
          reportTitle: 'SMS Records Report',
          contentLabel: 'Message Text',
          records: visibleRecords,
          includeFlags: false,
        );
      },
    );
  }
}
