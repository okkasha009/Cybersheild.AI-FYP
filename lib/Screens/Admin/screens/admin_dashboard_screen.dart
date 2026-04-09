import 'package:cybershield_ai/Screens/Admin/widgets/admin_record_card.dart';
import 'package:cybershield_ai/Screens/Admin/widgets/admin_section_header.dart';
import 'package:cybershield_ai/Screens/Admin/widgets/admin_summary_card.dart';
import 'package:cybershield_ai/constant/colors/colors.dart';
import 'package:cybershield_ai/data/services/admin_service.dart';
import 'package:flutter/material.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({
    super.key,
    required this.data,
    required this.onRefresh,
  });

  final AdminDashboardData data;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final recentRecords = data.allScans.take(8).toList(growable: false);

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          const AdminSectionHeader(
            title: 'Admin Dashboard',
            subtitle:
                'Live aggregate view from users, sms_scans, call_scans, and image_scans.',
          ),
          const SizedBox(height: 14),
          _buildSummaryCards(),
          const SizedBox(height: 16),
          _buildDistributionPanel(),
          const SizedBox(height: 18),
          AdminSectionHeader(
            title: 'Recent Scan Records',
            subtitle: recentRecords.isEmpty
                ? 'No records available yet.'
                : 'Latest ${recentRecords.length} records across all scan types.',
          ),
          const SizedBox(height: 10),
          if (recentRecords.isEmpty)
            _buildEmptyPanel('No scan records available.'),
          ...recentRecords.map(
            (record) => AdminRecordCard(
              record: record,
              contentLabel: _contentLabel(record.type),
              showFlags: true,
              dense: true,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCards() {
    final metrics = <_MetricEntry>[
      _MetricEntry(
        title: 'Total Users',
        value: data.users.length.toString(),
        icon: Icons.people_outline,
        accent: AppColors.brandCyan,
      ),
      _MetricEntry(
        title: 'Total SMS Scans',
        value: data.totalSmsScans.toString(),
        icon: Icons.sms_outlined,
        accent: AppColors.warningAmber,
      ),
      _MetricEntry(
        title: 'Total Call Scans',
        value: data.totalCallScans.toString(),
        icon: Icons.phone_in_talk_outlined,
        accent: AppColors.brandCyan,
      ),
      _MetricEntry(
        title: 'Total Image Scans',
        value: data.totalImageScans.toString(),
        icon: Icons.image_outlined,
        accent: AppColors.safeGreen,
      ),
      _MetricEntry(
        title: 'Scam Detections',
        value: data.totalScamDetections.toString(),
        icon: Icons.report_problem_outlined,
        accent: AppColors.threatRed,
      ),
      _MetricEntry(
        title: 'Safe Detections',
        value: data.totalSafeDetections.toString(),
        icon: Icons.verified_user_outlined,
        accent: AppColors.safeGreen,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 940 ? 3 : 2;
        final itemWidth = (width - ((columns - 1) * 12)) / columns;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: metrics
              .map(
                (metric) => SizedBox(
                  width: itemWidth,
                  child: AdminSummaryCard(
                    title: metric.title,
                    value: metric.value,
                    icon: metric.icon,
                    accent: metric.accent,
                  ),
                ),
              )
              .toList(growable: false),
        );
      },
    );
  }

  Widget _buildDistributionPanel() {
    final total = data.allScans.length;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Scan Distribution',
            style: TextStyle(
              color: AppColors.trustWhite,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          if (total == 0)
            const Text(
              'No scan data available yet.',
              style: TextStyle(
                color: AppColors.mutedSteel,
                fontSize: 13,
              ),
            )
          else ...[
            _distributionLine(
              'SMS',
              data.totalSmsScans,
              total,
              AppColors.warningAmber,
            ),
            const SizedBox(height: 10),
            _distributionLine(
              'Calls',
              data.totalCallScans,
              total,
              AppColors.brandCyan,
            ),
            const SizedBox(height: 10),
            _distributionLine(
              'Images',
              data.totalImageScans,
              total,
              AppColors.safeGreen,
            ),
          ],
        ],
      ),
    );
  }

  Widget _distributionLine(
    String label,
    int value,
    int total,
    Color accent,
  ) {
    final ratio = total == 0 ? 0.0 : value / total;
    final percent = ratio * 100;

    return Column(
      children: [
        Row(
          children: [
            Text(
              label,
              style: const TextStyle(
                color: AppColors.trustWhite,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            Text(
              '$value (${percent.toStringAsFixed(1)}%)',
              style: TextStyle(
                color: accent,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: ratio,
            backgroundColor: Colors.white.withOpacity(0.12),
            valueColor: AlwaysStoppedAnimation<Color>(accent),
            minHeight: 8,
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyPanel(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.18)),
      ),
      child: Text(
        message,
        style: const TextStyle(
          color: AppColors.mutedSteel,
          fontSize: 13,
        ),
      ),
    );
  }

  String _contentLabel(AdminScanType type) {
    switch (type) {
      case AdminScanType.sms:
        return 'Message Text';
      case AdminScanType.calls:
        return 'Transcript';
      case AdminScanType.images:
        return 'Image Path / Filename';
    }
  }
}

class _MetricEntry {
  const _MetricEntry({
    required this.title,
    required this.value,
    required this.icon,
    required this.accent,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color accent;
}
