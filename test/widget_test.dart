import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gymflow/app.dart';
import 'package:gymflow/features/auth/data/admin_model.dart';
import 'package:gymflow/features/auth/pages/login_page.dart';
import 'package:gymflow/features/auth/pages/register_page.dart';
import 'package:gymflow/features/auth/providers/auth_provider.dart';
import 'package:gymflow/features/check_in/data/check_in_models.dart';
import 'package:gymflow/features/check_in/pages/scan_result_page.dart';
import 'package:gymflow/features/dashboard/pages/dashboard_page.dart';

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

  testWidgets(
    'RegisterPage hanya memiliki 3 input (Nama, Email, Kata Sandi) dan memvalidasi form',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: RegisterPage()),
        ),
      );

      expect(find.byType(TextFormField), findsNWidgets(3));
      expect(find.text('Nama Admin'), findsOneWidget);
      expect(find.text('Email Admin'), findsOneWidget);
      expect(find.text('Kata Sandi'), findsOneWidget);

      final submitButton = find.widgetWithText(ElevatedButton, 'Daftar Admin');
      await tester.ensureVisible(submitButton);
      await tester.tap(submitButton);
      await tester.pump();

      expect(find.text('Nama admin wajib diisi.'), findsOneWidget);
      expect(find.text('Email admin wajib diisi.'), findsOneWidget);
      expect(find.text('Kata sandi wajib diisi.'), findsOneWidget);
    },
  );

  testWidgets(
    'DashboardPage menyamakan sapaan Halo dengan nama admin yang terdaftar',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentAdminProvider.overrideWith(
              (ref) async => const AdminProfile(
                id: 'adm-1',
                authUserId: 'uid-1',
                name: 'Rizky Pratama',
                email: 'rizky@contoh-gym.id',
              ),
            ),
          ],
          child: const MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: true),
              child: DashboardPage(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Halo, Rizky Pratama'), findsOneWidget);
    },
  );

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
