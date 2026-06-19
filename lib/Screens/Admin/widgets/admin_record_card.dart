import 'package:cybershield_ai/constant/colors/colors.dart';
import 'package:cybershield_ai/data/services/admin_service.dart';
import 'package:flutter/material.dart';

class AdminRecordCard extends StatelessWidget {
  const AdminRecordCard({
    super.key,
    required this.record,
    required this.contentLabel,
    this.showFlags = true,
    this.dense = false,
  });

  final AdminScanRecord record;
  final String contentLabel;
  final bool showFlags;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: EdgeInsets.all(dense ? 12 : 14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _pill(_typeLabel(record.type), _typeColor(record.type)),
              _pill(
                record.label.isEmpty ? 'unknown' : record.label,
                record.isScam ? AppColors.threatRed : AppColors.safeGreen,
              ),
              if (record.riskLevel.isNotEmpty)
                _pill(record.riskLevel, AppColors.warningAmber),
            ],
          ),
          const SizedBox(height: 10),
          _metadataLine('Probability', _formatProbability(record.probability)),
          const SizedBox(height: 4),
          _metadataLine('Timestamp', _formatTimestamp(record.timestamp)),
          const SizedBox(height: 4),
          _metadataLine('User ID', record.userId),
          const SizedBox(height: 4),
          _metadataLine(
            'User Name',
            record.userName.isEmpty ? '-' : record.userName,
          ),
          const SizedBox(height: 4),
          _metadataLine(
            'Email',
            record.userEmail.isEmpty ? '-' : record.userEmail,
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.2),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white.withOpacity(0.12)),
            ),
            child: RichText(
              text: TextSpan(
                style: const TextStyle(
                  color: AppColors.trustWhite,
                  fontSize: 12,
                  height: 1.45,
                ),
                children: [
                  TextSpan(
                    text: '$contentLabel: ',
                    style: TextStyle(
                      color: AppColors.trustWhite.withOpacity(0.72),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  TextSpan(
                    text: record.content.isEmpty ? '-' : record.content,
                  ),
                ],
              ),
              maxLines: dense ? 3 : null,
              overflow: dense ? TextOverflow.ellipsis : TextOverflow.visible,
              softWrap: true,
            ),
          ),
          if (showFlags && record.flags.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: record.flags
                  .map((flag) => _pill(flag, AppColors.warningAmber))
                  .toList(growable: false),
            ),
          ],
        ],
      ),
    );
  }

  Widget _metadataLine(String label, String value) {
    return RichText(
      text: TextSpan(
        style: const TextStyle(
          color: AppColors.trustWhite,
          fontSize: 12,
          height: 1.35,
        ),
        children: [
          TextSpan(
            text: '$label: ',
            style: TextStyle(
              color: AppColors.trustWhite.withOpacity(0.72),
              fontWeight: FontWeight.w600,
            ),
          ),
          TextSpan(
            text: value,
            style: const TextStyle(
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
      softWrap: true,
    );
  }

  Widget _pill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          height: 1,
        ),
      ),
    );
  }

  Color _typeColor(AdminScanType type) {
    switch (type) {
      case AdminScanType.sms:
        return AppColors.warningAmber;
      case AdminScanType.calls:
        return AppColors.brandCyan;
      case AdminScanType.images:
        return AppColors.safeGreen;
    }
  }

  String _typeLabel(AdminScanType type) {
    switch (type) {
      case AdminScanType.sms:
        return 'SMS';
      case AdminScanType.calls:
        return 'CALL';
      case AdminScanType.images:
        return 'IMAGE';
    }
  }

  String _formatTimestamp(DateTime timestamp) {
    if (timestamp.millisecondsSinceEpoch == 0) {
      return '-';
    }

    final local = timestamp.toLocal();
    final yyyy = local.year.toString().padLeft(4, '0');
    final mm = local.month.toString().padLeft(2, '0');
    final dd = local.day.toString().padLeft(2, '0');
    final hh = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    return '$yyyy-$mm-$dd $hh:$min';
  }

  String _formatProbability(double probability) {
    final percent = probability <= 1 ? probability * 100 : probability;
    return '${percent.toStringAsFixed(1)}%';
  }
}
