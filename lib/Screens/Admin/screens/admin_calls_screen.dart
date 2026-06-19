import 'package:cybershield_ai/Screens/Admin/screens/admin_records_screen_base.dart';
import 'package:cybershield_ai/data/services/admin_service.dart';
import 'package:cybershield_ai/data/services/report_export_service.dart';
import 'package:flutter/material.dart';

class AdminCallsScreen extends StatelessWidget {
  AdminCallsScreen({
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
      title: 'Call Records',
      subtitle: 'All call scan records from users/{uid}/call_scans.',
      searchHint: 'Search calls by user, email, label, risk, transcript, or flags',
      contentLabel: 'Transcript',
      records: records,
      onRefresh: onRefresh,
      showFlags: true,
      onExportPdf: (visibleRecords) {
        return _reportExportService.exportAdminRecordsPdf(
          context: context,
          reportTitle: 'Call Records Report',
          contentLabel: 'Transcript',
          records: visibleRecords,
          includeFlags: true,
        );
      },
    );
  }
}
