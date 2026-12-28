import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gymflow/app.dart';
import 'package:gymflow/features/auth/pages/login_page.dart';
import 'package:gymflow/features/check_in/data/check_in_models.dart';
import 'package:gymflow/features/check_in/pages/scan_result_page.dart';

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await initializeDateFormatting('id_ID');
  });

  testWidgets('GymFlowApp menampilkan splash lalu beralih ke navigasi utama', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: GymFlowApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 2800));
    await tester.pumpAndSettle();

    expect(find.text('Halo, Admin'), findsOneWidget);

    // Pindah ke tab Member dan Laporan melalui navigasi bawah
    await tester.tap(find.text('Member'));
    await tester.pumpAndSettle();
    expect(find.text('Daftar Member'), findsOneWidget);

    await tester.tap(find.text('Laporan'));
    await tester.pumpAndSettle();
    expect(find.text('Unduh'), findsOneWidget);
  });

  testWidgets('LoginPage memvalidasi input email dan kata sandi kosong', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: LoginPage()),
      ),
    );

    await tester.ensureVisible(find.text('Masuk ke Dashboard'));
    await tester.tap(find.text('Masuk ke Dashboard'));
    await tester.pump();

    expect(find.text('Email admin wajib diisi.'), findsOneWidget);
    expect(find.text('Kata sandi wajib diisi.'), findsOneWidget);
  });

  testWidgets('ScanResultPage menampilkan status Berhasil dan Ditolak', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: ScanResultPage(
            isSuccess: true,
            result: CheckInResult(
              success: true,
              method: 'qr',
              memberName: 'Budi Santoso',
              memberCode: 'GF-0001',
              planName: 'Bulanan',
              remainingDays: 20,
            ),
          ),
        ),
      ),
    );
    expect(find.text('Check-in Berhasil!'), findsOneWidget);
    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(find.text('20 Hari'), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: ScanResultPage(
            isSuccess: false,
            result: CheckInResult(
              success: false,
              method: 'qr',
              reason: 'Masa aktif keanggotaan kedaluwarsa atau belum aktif',
            ),
          ),
        ),
      ),
    );
    expect(find.text('Check-in Ditolak'), findsOneWidget);
    expect(
      find.text('Masa aktif keanggotaan kedaluwarsa atau belum aktif'),
      findsOneWidget,
    );
  });
}
