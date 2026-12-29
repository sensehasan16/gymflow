import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:gymflow/features/auth/data/admin_model.dart';
import 'package:gymflow/features/check_in/data/check_in_models.dart';
import 'package:gymflow/features/members/data/member_models.dart';
import 'package:gymflow/features/reports/data/report_models.dart';
import 'package:gymflow/features/reports/services/report_excel_exporter.dart';
import 'package:gymflow/features/reports/services/report_pdf_exporter.dart';
import 'package:gymflow/features/trainers/data/trainer_models.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  group('AdminProfile & MemberListItem', () {
    test('AdminProfile memangkas spasi nama dan aman jika kosong', () {
      final admin = AdminProfile.fromMap(
        {'id': 'a1', 'auth_user_id': 'u1', 'name': '  Budi Admin  '},
        email: 'admin@gymflow.id',
      );
      expect(admin.name, 'Budi Admin');

      final emptyNameAdmin = AdminProfile.fromMap(
        {'id': 'a2', 'auth_user_id': 'u2', 'name': '   '},
        email: 'admin2@gymflow.id',
      );
      expect(emptyNameAdmin.name, isEmpty);
    });

    test('MemberListItem mendeteksi paket harian (1 hari) tanpa kartu QR', () {
      final dailyMember = MemberListItem(
        id: 'm1',
        code: 'GF-0001',
        name: 'Andi',
        whatsapp: '6281234567890',
        gender: 'Laki-laki',
        qrToken: 'tok_daily',
        qrActive: true,
        isActive: true,
        createdAt: DateTime(2026, 12, 24),
        latestPlanName: 'Harian',
        latestPlanDurationDays: 1,
        statusCategory: MemberStatusCategory.active,
      );
      final monthlyMember = MemberListItem(
        id: 'm2',
        code: 'GF-0002',
        name: 'Siti',
        whatsapp: '6281234567891',
        gender: 'Perempuan',
        qrToken: 'tok_monthly',
        qrActive: true,
        isActive: true,
        createdAt: DateTime(2026, 12, 24),
        latestPlanName: 'Bulanan',
        latestPlanDurationDays: 30,
        statusCategory: MemberStatusCategory.active,
      );

      expect(dailyMember.isDailyPlanOnly, isTrue);
      expect(monthlyMember.isDailyPlanOnly, isFalse);
      expect(monthlyMember.statusLabel, 'Aktif');
    });
  });

  group('CheckInResult & TrainerBookingModel (PRD Skenario 10-13 & 16)', () {
    test('CheckInResult memetakan hasil berhasil dan ditolak dari RPC', () {
      final ok = CheckInResult.fromRpc(
        {
          'success': true,
          'member_id': 'm1',
          'member_name': 'Budi',
          'member_code': 'GF-0001',
          'plan_name': 'Bulanan',
          'remaining_days': 25,
          'method': 'qr',
        },
        fallbackMethod: 'qr',
      );
      expect(ok.success, isTrue);
      expect(ok.remainingDays, 25);

      final rejected = CheckInResult.fromRpc(
        {
          'success': false,
          'reason': 'Member sudah melakukan check-in hari ini',
        },
        fallbackMethod: 'manual',
      );
      expect(rejected.success, isFalse);
      expect(rejected.method, 'manual');
      expect(rejected.reason, contains('hari ini'));
    });

    test('Aturan pembayaran & pembatalan booking trainer berjalan ketat', () {
      final unpaidPending = TrainerBookingModel(
        id: 'b1',
        memberId: 'm1',
        memberName: 'Budi',
        memberCode: 'GF-0001',
        memberWhatsapp: '628123',
        trainerId: 't1',
        trainerName: 'Coach Andi',
        dates: [DateTime(2026, 12, 29), DateTime(2026, 12, 31)],
        startTime: '09:00:00',
        endTime: '10:00:00',
        sessionPrice: 150000,
        totalAmount: 300000,
        status: 'pending',
        paymentStatus: 'unpaid',
      );
      expect(unpaidPending.canMarkPaid, isTrue);
      expect(unpaidPending.canCancelOrReject, isTrue);

      final paidApproved = TrainerBookingModel(
        id: 'b2',
        memberId: 'm1',
        memberName: 'Budi',
        memberCode: 'GF-0001',
        memberWhatsapp: '628123',
        trainerId: 't1',
        trainerName: 'Coach Andi',
        dates: [DateTime(2026, 12, 29)],
        startTime: '09:00:00',
        endTime: '10:00:00',
        sessionPrice: 150000,
        totalAmount: 150000,
        status: 'approved',
        paymentStatus: 'paid',
      );
      expect(paidApproved.canMarkPaid, isFalse);
      expect(paidApproved.canCancelOrReject, isFalse);

      final cancelledBooking = TrainerBookingModel(
        id: 'b3',
        memberId: 'm1',
        memberName: 'Budi',
        memberCode: 'GF-0001',
        memberWhatsapp: '628123',
        trainerId: 't1',
        trainerName: 'Coach Andi',
        dates: [DateTime(2026, 12, 29)],
        startTime: '09:00:00',
        endTime: '10:00:00',
        sessionPrice: 150000,
        totalAmount: 150000,
        status: 'cancelled',
        paymentStatus: 'unpaid',
      );
      expect(cancelledBooking.canMarkPaid, isFalse);

      final legacyNoPrice = TrainerBookingModel(
        id: 'b4',
        memberId: 'm1',
        memberName: 'Budi',
        memberCode: 'GF-0001',
        memberWhatsapp: '628123',
        trainerId: 't1',
        trainerName: 'Coach Andi',
        dates: [DateTime(2026, 12, 20)],
        startTime: '09:00:00',
        endTime: '10:00:00',
        status: 'approved',
        paymentStatus: 'unpaid',
      );
      expect(legacyNoPrice.hasRecordedPrice, isFalse);
      expect(legacyNoPrice.canMarkPaid, isFalse);

      final midtransUnpaid = TrainerBookingModel(
        id: 'b5',
        memberId: 'm1',
        memberName: 'Budi',
        memberCode: 'GF-0001',
        memberWhatsapp: '628123',
        trainerId: 't1',
        trainerName: 'Coach Andi',
        dates: [DateTime(2026, 12, 30)],
        startTime: '09:00:00',
        endTime: '10:00:00',
        sessionPrice: 150000,
        totalAmount: 150000,
        status: 'pending',
        paymentStatus: 'unpaid',
        paymentMethod: 'midtrans',
        orderId: 'GFB-123',
      );
      expect(midtransUnpaid.isMidtrans, isTrue);
      expect(midtransUnpaid.paymentMethodLabel, 'Midtrans Sandbox');
      expect(midtransUnpaid.canMarkPaid, isFalse);
      expect(midtransUnpaid.canPayWithMidtrans, isTrue);

      final midtransPaid = TrainerBookingModel(
        id: 'b6',
        memberId: 'm1',
        memberName: 'Budi',
        memberCode: 'GF-0001',
        memberWhatsapp: '628123',
        trainerId: 't1',
        trainerName: 'Coach Andi',
        dates: [DateTime(2026, 12, 30)],
        startTime: '09:00:00',
        endTime: '10:00:00',
        sessionPrice: 150000,
        totalAmount: 150000,
        status: 'approved',
        paymentStatus: 'paid',
        paymentMethod: 'midtrans',
      );
      expect(midtransPaid.canMarkPaid, isFalse);
      expect(midtransPaid.canPayWithMidtrans, isFalse);
      expect(midtransPaid.canCancelOrReject, isFalse);
    });
  });

  group('Ekspor Laporan PDF & Excel (Tahap 15)', () {
    final sampleReport = const ReportSummary(
      periodLabel: 'Bulan Ini',
      totalRevenue: 1250000,
      trainerRevenue: 450000,
      trainerPaidCount: 3,
      totalCheckIns: 42,
      avgCheckInsPerDay: 1.5,
      newMembersCount: 5,
      activeMembersCount: 20,
      expiredMembersCount: 2,
      paidCount: 5,
      pendingCount: 1,
      rejectedCount: 0,
      cancelledCount: 1,
      revenueBuckets: [
        RevenueBucket(label: 'M1', amount: 250000),
        RevenueBucket(label: 'M2', amount: 500000),
        RevenueBucket(label: 'M3', amount: 250000),
        RevenueBucket(label: 'M4', amount: 250000),
      ],
      planDistribution: [
        PlanDistributionItem(planName: 'Bulanan', count: 15, percentage: 75),
        PlanDistributionItem(planName: '3 Bulan', count: 5, percentage: 25),
      ],
    );

    test('ReportExcelExporter menghasilkan 3 sheet rapi yang valid', () {
      final bytes = ReportExcelExporter.buildExcelBytes(
        report: sampleReport,
        period: ReportPeriod.thisMonth,
      );
      expect(bytes, isNotEmpty);

      final decoded = Excel.decodeBytes(bytes);
      expect(decoded.tables.keys, contains('Ringkasan'));
      expect(decoded.tables.keys, contains('Rincian Pendapatan'));
      expect(decoded.tables.keys, contains('Distribusi Paket'));
    });

    test('ReportPdfExporter menghasilkan dokumen PDF yang valid', () async {
      final pdfBytes = await ReportPdfExporter.buildPdfBytes(
        report: sampleReport,
        period: ReportPeriod.thisMonth,
      );
      expect(pdfBytes.length, greaterThan(500));
      final header = String.fromCharCodes(pdfBytes.sublist(0, 5));
      expect(header, '%PDF-');
    });
  });
}
