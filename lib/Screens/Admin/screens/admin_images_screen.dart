import 'package:cybershield_ai/Screens/Admin/screens/admin_records_screen_base.dart';
import 'package:cybershield_ai/data/services/admin_service.dart';
import 'package:cybershield_ai/data/services/report_export_service.dart';
import 'package:flutter/material.dart';

class AdminImagesScreen extends StatelessWidget {
  AdminImagesScreen({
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
      title: 'Image Records',
      subtitle: 'All image scan records from users/{uid}/image_scans.',
      searchHint: 'Search images by user, email, label, path, or filename',
      contentLabel: 'Image Path / Filename',
      records: records,
      onRefresh: onRefresh,
      showFlags: false,
      onExportPdf: (visibleRecords) {
        return _reportExportService.exportAdminRecordsPdf(
          context: context,
          reportTitle: 'Image Records Report',
          contentLabel: 'Image Path / Filename',
          records: visibleRecords,
          includeFlags: false,
        );
      },
    );
  }
}
