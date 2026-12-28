import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:gymflow/core/config/gym_config.dart';
import 'package:gymflow/core/utils/currency_formatter.dart';
import 'package:gymflow/core/utils/date_formatter.dart';
import 'package:gymflow/core/utils/whatsapp_helper.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  group('WhatsAppHelper (PRD Skenario 5 & 15)', () {
    test('menormalisasi nomor lokal 08xx, +62, dan 8xx ke format 628xx', () {
      expect(WhatsAppHelper.normalizePhone('081234567890'), '6281234567890');
      expect(
        WhatsAppHelper.normalizePhone('+62 812-3456-7890'),
        '6281234567890',
      );
      expect(WhatsAppHelper.normalizePhone('81234567890'), '6281234567890');
    });

    test('menolak nomor WhatsApp yang terlalu pendek atau tidak valid', () {
      expect(WhatsAppHelper.normalizePhone(''), isNull);
      expect(WhatsAppHelper.normalizePhone('12345'), isNull);
      expect(WhatsAppHelper.normalizePhone('abcde'), isNull);
    });

    test('membuat URI Click-to-Chat wa.me dengan teks ter-encode', () {
      final uri = WhatsAppHelper.buildClickToChatUri(
        phone: '081234567890',
        message: 'Halo Budi, kartu aktif!',
      );
      expect(uri.host, 'wa.me');
      expect(uri.path, '/6281234567890');
      expect(uri.queryParameters['text'], 'Halo Budi, kartu aktif!');
    });
  });

  group('CurrencyFormatter & DateFormatter', () {
    test('memformat nominal Rupiah tanpa desimal', () {
      expect(CurrencyFormatter.format(0), 'Rp0');
      expect(CurrencyFormatter.format(250000), 'Rp250.000');
      expect(CurrencyFormatter.format(2400000), 'Rp2.400.000');
    });

    test('memformat tanggal Indonesia dan waktu WIB', () {
      final sample = DateTime(2026, 12, 24, 8, 30);
      expect(DateFormatter.shortDate(sample), contains('2026'));
      expect(DateFormatter.fullDate(sample), contains('Desember 2026'));
      expect(DateFormatter.timeWib(sample), endsWith('WIB'));
    });
  });

  group('GymConfig', () {
    test('menerapkan nama & alamat gym kustom serta fallback ke default', () {
      GymConfig.apply(name: 'Power Gym', address: 'Jl. Merdeka 10');
      expect(GymConfig.gymName, 'Power Gym');
      expect(GymConfig.gymAddress, 'Jl. Merdeka 10');

      GymConfig.apply(name: '   ', address: '');
      expect(GymConfig.gymName, GymConfig.defaultGymName);
      expect(GymConfig.gymAddress, GymConfig.defaultGymAddress);
    });
  });
}
