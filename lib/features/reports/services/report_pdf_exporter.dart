import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../core/config/gym_config.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../data/report_models.dart';

/// Generator laporan PDF sesuai periode yang dipilih (Tahap 15).
class ReportPdfExporter {
  ReportPdfExporter._();

  /// Menormalisasi karakter tanda hubung/pemisah Unicode agar font PDF standar
  /// (Helvetica) merender seluruh teks tanpa karakter kotak/hilang.
  static String _pdfSafe(String text) {
    return text
        .replaceAll('\u2014', '-')
        .replaceAll('\u2013', '-')
        .replaceAll('\u00B7', '|');
  }

  static Future<void> exportAndPrint({
    required ReportSummary report,
    required ReportPeriod period,
  }) async {
    final bytes = await buildPdfBytes(report: report, period: period);
    final fileName =
        'Laporan_GymFlow_${period.label.replaceAll(' ', '_')}.pdf';

    await Printing.layoutPdf(
      name: fileName,
      onLayout: (_) async => bytes,
    );
  }

  static Future<Uint8List> buildPdfBytes({
    required ReportSummary report,
    required ReportPeriod period,
  }) async {
    final doc = pw.Document();
    final now = DateTime.now();

    final headerColor = PdfColor.fromHex('#0B132B');
    final accentColor = PdfColor.fromHex('#1C2541');
    final lightBg = PdfColor.fromHex('#F1F5F9');
    final borderColor = PdfColor.fromHex('#CBD5E1');

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          // Header Laporan
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              color: headerColor,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'LAPORAN OPERASIONAL & PENDAPATAN GYMFLOW',
                  style: pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 15,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  _pdfSafe('${GymConfig.gymName} | ${GymConfig.gymAddress}'),
                  style: const pw.TextStyle(
                    color: PdfColors.grey300,
                    fontSize: 10,
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'Periode: ${period.label}',
                      style: pw.TextStyle(
                        color: PdfColors.amber200,
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      'Dicetak: ${DateFormatter.shortDate(now)} ${DateFormatter.timeWib(now)}',
                      style: const pw.TextStyle(
                        color: PdfColors.grey300,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 18),

          // Ringkasan Utama
          pw.Text(
            '1. Ringkasan Keuangan & Aktivitas',
            style: pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
              color: accentColor,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.TableHelper.fromTextArray(
            border: pw.TableBorder.all(color: borderColor, width: 0.7),
            headerStyle: pw.TextStyle(
              color: PdfColors.white,
              fontWeight: pw.FontWeight.bold,
              fontSize: 10,
            ),
            headerDecoration: pw.BoxDecoration(color: accentColor),
            cellStyle: const pw.TextStyle(fontSize: 10),
            cellPadding: const pw.EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 7,
            ),
            oddRowDecoration: pw.BoxDecoration(color: lightBg),
            headers: const ['Indikator', 'Nilai', 'Keterangan'],
            data: [
              [
                'Pendapatan Membership',
                CurrencyFormatter.format(report.totalRevenue),
                '${report.paidCount} transaksi lunas',
              ],
              [
                'Pendapatan Trainer',
                CurrencyFormatter.format(report.trainerRevenue),
                '${report.trainerPaidCount} booking lunas (terpisah)',
              ],
              [
                'Total Check-in',
                '${report.totalCheckIns} kunjungan',
                'Rata-rata ${report.avgCheckInsPerDay.toStringAsFixed(1)}/hari',
              ],
              ['Member Baru', '${report.newMembersCount}', 'Pada periode ini'],
              ['Member Aktif', '${report.activeMembersCount}', 'Saat ini'],
              [
                'Membership Kedaluwarsa',
                '${report.expiredMembersCount}',
                'Perlu perpanjangan',
              ],
            ],
          ),
          pw.SizedBox(height: 16),

          // Status Transaksi
          pw.Text(
            '2. Status Transaksi Membership',
            style: pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
              color: accentColor,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.TableHelper.fromTextArray(
            border: pw.TableBorder.all(color: borderColor, width: 0.7),
            headerStyle: pw.TextStyle(
              color: PdfColors.white,
              fontWeight: pw.FontWeight.bold,
              fontSize: 10,
            ),
            headerDecoration: pw.BoxDecoration(color: accentColor),
            cellStyle: const pw.TextStyle(fontSize: 10),
            cellPadding: const pw.EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 7,
            ),
            oddRowDecoration: pw.BoxDecoration(color: lightBg),
            headers: const ['Status', 'Jumlah Transaksi'],
            data: [
              ['Lunas (Paid)', '${report.paidCount}'],
              ['Menunggu (Pending)', '${report.pendingCount}'],
              ['Ditolak (Rejected)', '${report.rejectedCount}'],
              ['Dibatalkan (Cancelled)', '${report.cancelledCount}'],
            ],
          ),
          pw.SizedBox(height: 16),

          // Rincian Pendapatan
          pw.Text(
            period == ReportPeriod.thisMonth
                ? '3. Pendapatan Mingguan (Membership)'
                : '3. Pendapatan Bulanan (Membership)',
            style: pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
              color: accentColor,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.TableHelper.fromTextArray(
            border: pw.TableBorder.all(color: borderColor, width: 0.7),
            headerStyle: pw.TextStyle(
              color: PdfColors.white,
              fontWeight: pw.FontWeight.bold,
              fontSize: 10,
            ),
            headerDecoration: pw.BoxDecoration(color: accentColor),
            cellStyle: const pw.TextStyle(fontSize: 10),
            cellPadding: const pw.EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 7,
            ),
            oddRowDecoration: pw.BoxDecoration(color: lightBg),
            headers: const ['Sub-Periode', 'Pendapatan Membership'],
            data: report.revenueBuckets
                .map((b) => [b.label, CurrencyFormatter.format(b.amount)])
                .toList(),
          ),
          pw.SizedBox(height: 16),

          // Distribusi Paket Aktif
          pw.Text(
            '4. Distribusi Paket Aktif',
            style: pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
              color: accentColor,
            ),
          ),
          pw.SizedBox(height: 8),
          if (report.planDistribution.isEmpty)
            pw.Text(
              'Belum ada membership aktif.',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
            )
          else
            pw.TableHelper.fromTextArray(
              border: pw.TableBorder.all(color: borderColor, width: 0.7),
              headerStyle: pw.TextStyle(
                color: PdfColors.white,
                fontWeight: pw.FontWeight.bold,
                fontSize: 10,
              ),
              headerDecoration: pw.BoxDecoration(color: accentColor),
              cellStyle: const pw.TextStyle(fontSize: 10),
              cellPadding: const pw.EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 7,
              ),
              oddRowDecoration: pw.BoxDecoration(color: lightBg),
              headers: const ['Nama Paket', 'Jumlah Aktif', 'Persentase'],
              data: report.planDistribution
                  .map(
                    (p) => [
                      _pdfSafe(p.planName),
                      '${p.count}',
                      '${p.percentage.toStringAsFixed(0)}%',
                    ],
                  )
                  .toList(),
            ),
        ],
      ),
    );

    return doc.save();
  }
}
