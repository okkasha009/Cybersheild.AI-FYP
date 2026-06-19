import 'dart:typed_data';

import 'package:cybershield_ai/data/services/admin_service.dart';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class ReportExportService {
  Future<void> exportAdminRecordsPdf({
    required BuildContext context,
    required String reportTitle,
    required String contentLabel,
    required List<AdminScanRecord> records,
    bool includeFlags = false,
  }) async {
    final pdfBytes = await _buildPdf(
      reportTitle: reportTitle,
      contentLabel: contentLabel,
      records: records,
      includeFlags: includeFlags,
    );

    final fileName = _buildFileName(reportTitle);

    await Printing.layoutPdf(
      name: fileName,
      onLayout: (_) async => pdfBytes,
    );
  }

  Future<Uint8List> _buildPdf({
    required String reportTitle,
    required String contentLabel,
    required List<AdminScanRecord> records,
    required bool includeFlags,
  }) async {
    final document = pw.Document();
    final generatedAt = DateTime.now();

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(28, 30, 28, 30),
        build: (context) {
          return [
            pw.Text(
              reportTitle,
              style: pw.TextStyle(
                fontSize: 20,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 6),
            pw.Text(
              'Generated: ${_formatDateTime(generatedAt)}',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
            ),
            pw.Text(
              'Total records: ${records.length}',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
            ),
            pw.SizedBox(height: 14),
            if (records.isEmpty)
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey400),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Text(
                  'No records available for export.',
                  style: const pw.TextStyle(fontSize: 11),
                ),
              )
            else
              ...records.asMap().entries.map((entry) {
                final index = entry.key;
                final record = entry.value;
                return _recordBlock(
                  index: index,
                  record: record,
                  contentLabel: contentLabel,
                  includeFlags: includeFlags,
                );
              }),
          ];
        },
      ),
    );

    return document.save();
  }

  pw.Widget _recordBlock({
    required int index,
    required AdminScanRecord record,
    required String contentLabel,
    required bool includeFlags,
  }) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 10),
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: pw.BorderRadius.circular(6),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            '#${index + 1}  ${record.label.isEmpty ? 'unknown' : record.label}',
            style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          _line('User Name', record.userName.isEmpty ? '-' : record.userName),
          _line('User Email', record.userEmail.isEmpty ? '-' : record.userEmail),
          _line('User ID', record.userId),
          _line('Probability', _formatProbability(record.probability)),
          _line('Risk Level', record.riskLevel.isEmpty ? '-' : record.riskLevel),
          _line('Timestamp', _formatDateTime(record.timestamp)),
          if (includeFlags)
            _line(
              'Flags',
              record.flags.isEmpty ? '-' : record.flags.join(', '),
            ),
          _line(contentLabel, record.content.isEmpty ? '-' : record.content),
        ],
      ),
    );
  }

  pw.Widget _line(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 3),
      child: pw.RichText(
        text: pw.TextSpan(
          children: [
            pw.TextSpan(
              text: '$label: ',
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.grey800,
              ),
            ),
            pw.TextSpan(
              text: value,
              style: const pw.TextStyle(
                fontSize: 10,
                color: PdfColors.grey800,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _buildFileName(String reportTitle) {
    final normalized = reportTitle
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
    final date = DateTime.now();
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '${normalized}_$y$m$d.pdf';
  }

  String _formatDateTime(DateTime dateTime) {
    if (dateTime.millisecondsSinceEpoch == 0) {
      return '-';
    }

    final local = dateTime.toLocal();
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
