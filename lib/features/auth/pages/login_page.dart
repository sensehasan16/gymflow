import 'package:flutter/material.dart';

import '../../../core/config/env_config.dart';
import '../../../core/constants/app_colors.dart';

/// Halaman Login admin (tahap penuh akan dikerjakan pada Tahap 3).
class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Masuk Admin',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Kelola member, check-in QR, dan transaksi harian gym.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: EnvConfig.isConfigured
                              ? AppColors.success
                              : AppColors.warning,
                        ),
                      ),
                      child: Text(
                        EnvConfig.isConfigured
                            ? 'Koneksi Supabase siap. Form login akan diaktifkan pada Tahap 3.'
                            : 'Konfigurasi Supabase belum diisi di env.json. Isi SUPABASE_URL dan SUPABASE_ANON_KEY lalu jalankan dengan --dart-define-from-file=env.json.',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
