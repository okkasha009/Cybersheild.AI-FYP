import 'package:cybershield_ai/Screens/Admin/widgets/admin_record_card.dart';
import 'package:cybershield_ai/Screens/Admin/widgets/admin_search_field.dart';
import 'package:cybershield_ai/Screens/Admin/widgets/admin_section_header.dart';
import 'package:cybershield_ai/constant/colors/colors.dart';
import 'package:cybershield_ai/data/services/admin_service.dart';
import 'package:flutter/material.dart';

class AdminRecordsScreenBase extends StatefulWidget {
  const AdminRecordsScreenBase({
    super.key,
    required this.title,
    required this.subtitle,
    required this.searchHint,
    required this.contentLabel,
    required this.records,
    required this.onRefresh,
    this.showFlags = true,
    this.onExportPdf,
  });

  final String title;
  final String subtitle;
  final String searchHint;
  final String contentLabel;
  final List<AdminScanRecord> records;
  final Future<void> Function() onRefresh;
  final bool showFlags;
  final Future<void> Function(List<AdminScanRecord> visibleRecords)? onExportPdf;

  @override
  State<AdminRecordsScreenBase> createState() => _AdminRecordsScreenBaseState();
}

class _AdminRecordsScreenBaseState extends State<AdminRecordsScreenBase> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  bool _isExportingPdf = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filteredRecords = _filteredRecords(widget.records, _query);

    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          AdminSectionHeader(
            title: widget.title,
            subtitle: widget.subtitle,
            trailing: widget.onExportPdf == null
                ? null
                : OutlinedButton.icon(
                    onPressed: _isExportingPdf
                        ? null
                        : () => _exportPdf(filteredRecords),
                    icon: _isExportingPdf
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.picture_as_pdf_outlined, size: 16),
                    label: const Text('Export PDF'),
                  ),
          ),
          const SizedBox(height: 12),
          AdminSearchField(
            hintText: widget.searchHint,
            controller: _searchController,
            onChanged: (value) {
              setState(() {
                _query = value.trim().toLowerCase();
              });
            },
          ),
          const SizedBox(height: 10),
          Text(
            'Showing ${filteredRecords.length} of ${widget.records.length} records',
            style: TextStyle(
              color: AppColors.trustWhite.withOpacity(0.78),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 10),
          if (filteredRecords.isEmpty)
            _buildEmptyState()
          else
            ...filteredRecords.map(
              (record) => AdminRecordCard(
                record: record,
                contentLabel: widget.contentLabel,
                showFlags: widget.showFlags,
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _exportPdf(List<AdminScanRecord> filteredRecords) async {
    final onExportPdf = widget.onExportPdf;
    if (onExportPdf == null || _isExportingPdf) {
      return;
    }

    setState(() {
      _isExportingPdf = true;
    });

    try {
      await onExportPdf(filteredRecords);
    } catch (_) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('PDF export failed. Please try again.'),
          backgroundColor: AppColors.threatRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isExportingPdf = false;
        });
      }
    }
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.18)),
      ),
      child: const Text(
        'No records match your search.',
        style: TextStyle(color: AppColors.mutedSteel, fontSize: 13),
      ),
    );
  }

  List<AdminScanRecord> _filteredRecords(
    List<AdminScanRecord> records,
    String query,
  ) {
    if (query.isEmpty) {
      return records;
    }

    return records.where((record) {
      return record.userId.toLowerCase().contains(query) ||
          record.userName.toLowerCase().contains(query) ||
          record.userEmail.toLowerCase().contains(query) ||
          record.label.toLowerCase().contains(query) ||
          record.riskLevel.toLowerCase().contains(query) ||
          record.content.toLowerCase().contains(query) ||
          record.flags.any((flag) => flag.toLowerCase().contains(query));
    }).toList(growable: false);
  }
}
