import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';

/// Halaman Perlu Tindakan yang dibuka dari ikon lonceng Dashboard.
class NeedsActionPage extends StatelessWidget {
  const NeedsActionPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Perlu Tindakan')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Daftar pembayaran menunggu verifikasi dan membership berakhir dalam 7 hari akan tampil di sini.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
      ),
    );
  }
}
