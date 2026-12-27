import 'dart:typed_data';

import 'package:excel/excel.dart';

import '../../../core/config/gym_config.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../data/report_models.dart';
import 'file_exporter_stub.dart'
    if (dart.library.io) 'file_exporter_io.dart'
    if (dart.library.js_interop) 'file_exporter_web.dart';

/// Generator laporan Excel (.xlsx) dengan tabel terstruktur, border rapi,
/// dan lebar kolom yang diatur eksplisit agar tidak terpotong (Tahap 15).
class ReportExcelExporter {
  ReportExcelExporter._();

  static final ExcelColor _navyHeader = ExcelColor.fromHexString('#FF0B132B');
  static final ExcelColor _cardHeader = ExcelColor.fromHexString('#FF1C2541');
  static final ExcelColor _sectionBg = ExcelColor.fromHexString('#FFE2E8F0');
  static final ExcelColor _zebraBg = ExcelColor.fromHexString('#FFF8FAFC');
  static final ExcelColor _white = ExcelColor.fromHexString('#FFFFFFFF');
  static final ExcelColor _darkText = ExcelColor.fromHexString('#FF0F172A');
  static final Border _thinBorder = Border(
    borderStyle: BorderStyle.Thin,
    borderColorHex: ExcelColor.fromHexString('#FFCBD5E1'),
  );

  static Future<String> exportExcel({
    required ReportSummary report,
    required ReportPeriod period,
  }) async {
    final bytes = buildExcelBytes(report: report, period: period);
    final fileName =
        'Laporan_GymFlow_${period.label.replaceAll(' ', '_')}.xlsx';

    return saveAndShareBinaryFile(
      bytes: bytes,
      fileName: fileName,
      mimeType:
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    );
  }

  static Uint8List buildExcelBytes({
    required ReportSummary report,
    required ReportPeriod period,
  }) {
    final excel = Excel.createExcel();
    final defaultSheet = excel.getDefaultSheet();

    final summarySheet = excel['Ringkasan'];
    final revenueSheet = excel['Rincian Pendapatan'];
    final planSheet = excel['Distribusi Paket'];

    if (defaultSheet != null && defaultSheet != 'Ringkasan') {
      excel.delete(defaultSheet);
    }

    _buildSummarySheet(summarySheet, report: report, period: period);
    _buildRevenueSheet(revenueSheet, report: report, period: period);
    _buildPlanSheet(planSheet, report: report);

    final encoded = excel.encode();
    if (encoded == null) {
      throw Exception('Gagal membuat file Excel.');
    }
    return Uint8List.fromList(encoded);
  }

  static CellStyle _titleStyle() => CellStyle(
    bold: true,
    fontSize: 13,
    fontColorHex: _white,
    backgroundColorHex: _navyHeader,
    horizontalAlign: HorizontalAlign.Left,
    verticalAlign: VerticalAlign.Center,
  );

  static CellStyle _sectionStyle() => CellStyle(
    bold: true,
    fontSize: 11,
    fontColorHex: _darkText,
    backgroundColorHex: _sectionBg,
    horizontalAlign: HorizontalAlign.Left,
    verticalAlign: VerticalAlign.Center,
    leftBorder: _thinBorder,
    rightBorder: _thinBorder,
    topBorder: _thinBorder,
    bottomBorder: _thinBorder,
  );

  static CellStyle _tableHeaderStyle({
    HorizontalAlign align = HorizontalAlign.Left,
  }) => CellStyle(
    bold: true,
    fontSize: 10,
    fontColorHex: _white,
    backgroundColorHex: _cardHeader,
    horizontalAlign: align,
    verticalAlign: VerticalAlign.Center,
    leftBorder: _thinBorder,
    rightBorder: _thinBorder,
    topBorder: _thinBorder,
    bottomBorder: _thinBorder,
  );

  static CellStyle _cellStyle({
    bool zebra = false,
    bool bold = false,
    HorizontalAlign align = HorizontalAlign.Left,
  }) => CellStyle(
    bold: bold,
    fontSize: 10,
    fontColorHex: _darkText,
    backgroundColorHex: zebra ? _zebraBg : _white,
    horizontalAlign: align,
    verticalAlign: VerticalAlign.Center,
    leftBorder: _thinBorder,
    rightBorder: _thinBorder,
    topBorder: _thinBorder,
    bottomBorder: _thinBorder,
  );

  static void _setStyledCell(
    Sheet sheet, {
    required int col,
    required int row,
    required CellValue value,
    required CellStyle style,
  }) {
    final index = CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row);
    final cell = sheet.cell(index);
    cell.value = value;
    cell.cellStyle = style;
  }

  static void _buildSummarySheet(
    Sheet sheet, {
    required ReportSummary report,
    required ReportPeriod period,
  }) {
    final now = DateTime.now();

    // Atur lebar kolom agar tidak ada teks/angka terpotong
    sheet.setColumnWidth(0, 34);
    sheet.setColumnWidth(1, 24);
    sheet.setColumnWidth(2, 34);

    // Judul utama (merged A1:C1)
    sheet.merge(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0),
      CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: 0),
    );
    _setStyledCell(
      sheet,
      col: 0,
      row: 0,
      value: TextCellValue('LAPORAN OPERASIONAL & PENDAPATAN GYMFLOW'),
      style: _titleStyle(),
    );
    sheet.setRowHeight(0, 28);

    _setStyledCell(
      sheet,
      col: 0,
      row: 1,
      value: TextCellValue('Tempat Gym'),
      style: _cellStyle(bold: true),
    );
    _setStyledCell(
      sheet,
      col: 1,
      row: 1,
      value: TextCellValue(GymConfig.gymName),
      style: _cellStyle(),
    );
    _setStyledCell(
      sheet,
      col: 2,
      row: 1,
      value: TextCellValue('Periode: ${period.label}'),
      style: _cellStyle(bold: true),
    );

    _setStyledCell(
      sheet,
      col: 0,
      row: 2,
      value: TextCellValue('Tanggal Ekspor'),
      style: _cellStyle(bold: true),
    );
    _setStyledCell(
      sheet,
      col: 1,
      row: 2,
      value: TextCellValue(
        '${DateFormatter.shortDate(now)} ${DateFormatter.timeWib(now)}',
      ),
      style: _cellStyle(),
    );
    _setStyledCell(
      sheet,
      col: 2,
      row: 2,
      value: TextCellValue(''),
      style: _cellStyle(),
    );

    // Bagian 1: Ringkasan Keuangan & Aktivitas
    sheet.merge(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 4),
      CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: 4),
    );
    _setStyledCell(
      sheet,
      col: 0,
      row: 4,
      value: TextCellValue('1. Ringkasan Keuangan & Aktivitas'),
      style: _sectionStyle(),
    );
    sheet.setRowHeight(4, 24);

    _setStyledCell(
      sheet,
      col: 0,
      row: 5,
      value: TextCellValue('Indikator'),
      style: _tableHeaderStyle(),
    );
    _setStyledCell(
      sheet,
      col: 1,
      row: 5,
      value: TextCellValue('Nilai'),
      style: _tableHeaderStyle(align: HorizontalAlign.Right),
    );
    _setStyledCell(
      sheet,
      col: 2,
      row: 5,
      value: TextCellValue('Keterangan'),
      style: _tableHeaderStyle(),
    );
    sheet.setRowHeight(5, 22);

    final summaryRows = [
      (
        'Pendapatan Membership',
        CurrencyFormatter.format(report.totalRevenue),
        '${report.paidCount} transaksi lunas',
      ),
      (
        'Pendapatan Trainer',
        CurrencyFormatter.format(report.trainerRevenue),
        '${report.trainerPaidCount} booking lunas (terpisah)',
      ),
      (
        'Total Check-in',
        '${report.totalCheckIns} kunjungan',
        'Rata-rata ${report.avgCheckInsPerDay.toStringAsFixed(1)}/hari',
      ),
      ('Member Baru', '${report.newMembersCount}', 'Terdaftar pada periode'),
      ('Member Aktif', '${report.activeMembersCount}', 'Saat ini'),
      (
        'Membership Kedaluwarsa',
        '${report.expiredMembersCount}',
        'Perlu perpanjangan',
      ),
    ];

    for (var i = 0; i < summaryRows.length; i++) {
      final r = 6 + i;
      final zebra = i.isOdd;
      final row = summaryRows[i];
      _setStyledCell(
        sheet,
        col: 0,
        row: r,
        value: TextCellValue(row.$1),
        style: _cellStyle(zebra: zebra, bold: i < 2),
      );
      _setStyledCell(
        sheet,
        col: 1,
        row: r,
        value: TextCellValue(row.$2),
        style: _cellStyle(
          zebra: zebra,
          bold: true,
          align: HorizontalAlign.Right,
        ),
      );
      _setStyledCell(
        sheet,
        col: 2,
        row: r,
        value: TextCellValue(row.$3),
        style: _cellStyle(zebra: zebra),
      );
      sheet.setRowHeight(r, 20);
    }

    // Bagian 2: Status Transaksi Membership
    const txHeaderRow = 13;
    sheet.merge(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: txHeaderRow),
      CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: txHeaderRow),
    );
    _setStyledCell(
      sheet,
      col: 0,
      row: txHeaderRow,
      value: TextCellValue('2. Status Transaksi Membership'),
      style: _sectionStyle(),
    );
    sheet.setRowHeight(txHeaderRow, 24);

    _setStyledCell(
      sheet,
      col: 0,
      row: txHeaderRow + 1,
      value: TextCellValue('Status Transaksi'),
      style: _tableHeaderStyle(),
    );
    _setStyledCell(
      sheet,
      col: 1,
      row: txHeaderRow + 1,
      value: TextCellValue('Jumlah'),
      style: _tableHeaderStyle(align: HorizontalAlign.Right),
    );
    sheet.setRowHeight(txHeaderRow + 1, 22);

    final statusRows = [
      ('Lunas (Paid)', report.paidCount),
      ('Menunggu (Pending)', report.pendingCount),
      ('Ditolak (Rejected)', report.rejectedCount),
      ('Dibatalkan (Cancelled)', report.cancelledCount),
    ];

    for (var i = 0; i < statusRows.length; i++) {
      final r = txHeaderRow + 2 + i;
      final zebra = i.isOdd;
      _setStyledCell(
        sheet,
        col: 0,
        row: r,
        value: TextCellValue(statusRows[i].$1),
        style: _cellStyle(zebra: zebra),
      );
      _setStyledCell(
        sheet,
        col: 1,
        row: r,
        value: IntCellValue(statusRows[i].$2),
        style: _cellStyle(zebra: zebra, align: HorizontalAlign.Right),
      );
      sheet.setRowHeight(r, 20);
    }
  }

  static void _buildRevenueSheet(
    Sheet sheet, {
    required ReportSummary report,
    required ReportPeriod period,
  }) {
    sheet.setColumnWidth(0, 24);
    sheet.setColumnWidth(1, 30);
    sheet.setColumnWidth(2, 28);

    sheet.merge(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0),
      CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: 0),
    );
    _setStyledCell(
      sheet,
      col: 0,
      row: 0,
      value: TextCellValue(
        'RINCIAN PENDAPATAN MEMBERSHIP (${period.label.toUpperCase()})',
      ),
      style: _titleStyle(),
    );
    sheet.setRowHeight(0, 28);

    _setStyledCell(
      sheet,
      col: 0,
      row: 2,
      value: TextCellValue('Sub-Periode'),
      style: _tableHeaderStyle(),
    );
    _setStyledCell(
      sheet,
      col: 1,
      row: 2,
      value: TextCellValue('Nominal (Rp)'),
      style: _tableHeaderStyle(align: HorizontalAlign.Right),
    );
    _setStyledCell(
      sheet,
      col: 2,
      row: 2,
      value: TextCellValue('Format Rupiah'),
      style: _tableHeaderStyle(align: HorizontalAlign.Right),
    );
    sheet.setRowHeight(2, 22);

    var total = 0;
    for (var i = 0; i < report.revenueBuckets.length; i++) {
      final b = report.revenueBuckets[i];
      total += b.amount;
      final r = 3 + i;
      final zebra = i.isOdd;
      _setStyledCell(
        sheet,
        col: 0,
        row: r,
        value: TextCellValue(b.label),
        style: _cellStyle(zebra: zebra),
      );
      _setStyledCell(
        sheet,
        col: 1,
        row: r,
        value: IntCellValue(b.amount),
        style: _cellStyle(zebra: zebra, align: HorizontalAlign.Right),
      );
      _setStyledCell(
        sheet,
        col: 2,
        row: r,
        value: TextCellValue(CurrencyFormatter.format(b.amount)),
        style: _cellStyle(zebra: zebra, align: HorizontalAlign.Right),
      );
      sheet.setRowHeight(r, 20);
    }

    final totalRow = 3 + report.revenueBuckets.length;
    _setStyledCell(
      sheet,
      col: 0,
      row: totalRow,
      value: TextCellValue('TOTAL MEMBERSHIP'),
      style: _sectionStyle(),
    );
    _setStyledCell(
      sheet,
      col: 1,
      row: totalRow,
      value: IntCellValue(total),
      style: _cellStyle(zebra: true, bold: true, align: HorizontalAlign.Right),
    );
    _setStyledCell(
      sheet,
      col: 2,
      row: totalRow,
      value: TextCellValue(CurrencyFormatter.format(total)),
      style: _cellStyle(zebra: true, bold: true, align: HorizontalAlign.Right),
    );
    sheet.setRowHeight(totalRow, 22);
  }

  static void _buildPlanSheet(Sheet sheet, {required ReportSummary report}) {
    sheet.setColumnWidth(0, 30);
    sheet.setColumnWidth(1, 18);
    sheet.setColumnWidth(2, 18);

    sheet.merge(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0),
      CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: 0),
    );
    _setStyledCell(
      sheet,
      col: 0,
      row: 0,
      value: TextCellValue('DISTRIBUSI PAKET AKTIF'),
      style: _titleStyle(),
    );
    sheet.setRowHeight(0, 28);

    _setStyledCell(
      sheet,
      col: 0,
      row: 2,
      value: TextCellValue('Nama Paket'),
      style: _tableHeaderStyle(),
    );
    _setStyledCell(
      sheet,
      col: 1,
      row: 2,
      value: TextCellValue('Jumlah Aktif'),
      style: _tableHeaderStyle(align: HorizontalAlign.Right),
    );
    _setStyledCell(
      sheet,
      col: 2,
      row: 2,
      value: TextCellValue('Persentase'),
      style: _tableHeaderStyle(align: HorizontalAlign.Right),
    );
    sheet.setRowHeight(2, 22);

    var totalCount = 0;
    for (var i = 0; i < report.planDistribution.length; i++) {
      final p = report.planDistribution[i];
      totalCount += p.count;
      final r = 3 + i;
      final zebra = i.isOdd;
      _setStyledCell(
        sheet,
        col: 0,
        row: r,
        value: TextCellValue(p.planName),
        style: _cellStyle(zebra: zebra),
      );
      _setStyledCell(
        sheet,
        col: 1,
        row: r,
        value: IntCellValue(p.count),
        style: _cellStyle(zebra: zebra, align: HorizontalAlign.Right),
      );
      _setStyledCell(
        sheet,
        col: 2,
        row: r,
        value: TextCellValue('${p.percentage.toStringAsFixed(1)}%'),
        style: _cellStyle(zebra: zebra, align: HorizontalAlign.Right),
      );
      sheet.setRowHeight(r, 20);
    }

    final totalRow = 3 + report.planDistribution.length;
    _setStyledCell(
      sheet,
      col: 0,
      row: totalRow,
      value: TextCellValue('TOTAL AKTIF'),
      style: _sectionStyle(),
    );
    _setStyledCell(
      sheet,
      col: 1,
      row: totalRow,
      value: IntCellValue(totalCount),
      style: _cellStyle(zebra: true, bold: true, align: HorizontalAlign.Right),
    );
    _setStyledCell(
      sheet,
      col: 2,
      row: totalRow,
      value: TextCellValue(totalCount > 0 ? '100.0%' : '0.0%'),
      style: _cellStyle(zebra: true, bold: true, align: HorizontalAlign.Right),
    );
    sheet.setRowHeight(totalRow, 22);
  }
}
