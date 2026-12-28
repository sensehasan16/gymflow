import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/config/gym_config.dart';

/// Model pengaturan profil gym yang tersimpan secara persisten di perangkat.
class GymProfileSettings {
  const GymProfileSettings({
    required this.gymName,
    required this.gymAddress,
    this.bannerBytes,
  });

  final String gymName;
  final String gymAddress;
  final Uint8List? bannerBytes;
}

class GymSettingsNotifier extends AsyncNotifier<GymProfileSettings> {
  static const _keyName = 'gym_profile_name';
  static const _keyAddress = 'gym_profile_address';
  static const _keyBannerB64 = 'gym_profile_banner_b64';

  @override
  Future<GymProfileSettings> build() async {
    final prefs = await SharedPreferences.getInstance();
    final savedName = prefs.getString(_keyName)?.trim();
    final savedAddress = prefs.getString(_keyAddress)?.trim();
    final savedBannerB64 = prefs.getString(_keyBannerB64);

    final name = (savedName != null && savedName.isNotEmpty)
        ? savedName
        : GymConfig.defaultGymName;
    final address = (savedAddress != null && savedAddress.isNotEmpty)
        ? savedAddress
        : GymConfig.defaultGymAddress;

    Uint8List? bannerBytes;
    if (savedBannerB64 != null && savedBannerB64.isNotEmpty) {
      try {
        bannerBytes = base64Decode(savedBannerB64);
      } catch (_) {
        bannerBytes = null;
      }
    }

    GymConfig.apply(name: name, address: address);

    return GymProfileSettings(
      gymName: name,
      gymAddress: address,
      bannerBytes: bannerBytes,
    );
  }

  Future<void> saveSettings({
    required String gymName,
    required String gymAddress,
    Uint8List? newBannerBytes,
    bool resetToDefaultBanner = false,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final cleanName = gymName.trim().isNotEmpty
        ? gymName.trim()
        : GymConfig.defaultGymName;
    final cleanAddress = gymAddress.trim().isNotEmpty
        ? gymAddress.trim()
        : GymConfig.defaultGymAddress;

    await prefs.setString(_keyName, cleanName);
    await prefs.setString(_keyAddress, cleanAddress);

    Uint8List? finalBanner = state.asData?.value.bannerBytes;

    if (resetToDefaultBanner) {
      await prefs.remove(_keyBannerB64);
      finalBanner = null;
    } else if (newBannerBytes != null) {
      final optimized = _optimizeBannerBytes(newBannerBytes);
      await prefs.setString(_keyBannerB64, base64Encode(optimized));
      finalBanner = optimized;
    }

    GymConfig.apply(name: cleanName, address: cleanAddress);

    state = AsyncData(
      GymProfileSettings(
        gymName: cleanName,
        gymAddress: cleanAddress,
        bannerBytes: finalBanner,
      ),
    );
  }

  /// Mengoptimalkan foto banner (maks lebar 1200 px, JPEG kualitas 86)
  /// agar tajam di kotak banner dan ringan disimpan di semua platform.
  Uint8List _optimizeBannerBytes(Uint8List rawBytes) {
    try {
      final decoded = img.decodeImage(rawBytes);
      if (decoded == null) return rawBytes;
      final resized = decoded.width > 1200
          ? img.copyResize(decoded, width: 1200)
          : decoded;
      return Uint8List.fromList(img.encodeJpg(resized, quality: 86));
    } catch (_) {
      return rawBytes;
    }
  }
}

final gymSettingsProvider =
    AsyncNotifierProvider<GymSettingsNotifier, GymProfileSettings>(
  GymSettingsNotifier.new,
);
