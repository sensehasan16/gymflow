import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';

/// Halaman Laporan operasional & pendapatan (implementasi lengkap pada Tahap 13).
class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 112),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Laporan',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              SizedBox(height: 16),
              Expanded(
                child: Center(
                  child: Text(
                    'Ringkasan pendapatan dan grafik kunjungan akan dimuat pada Tahap 13.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
