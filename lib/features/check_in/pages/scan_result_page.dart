import 'package:flutter/material.dart';

/// Halaman Hasil Scan Check-in (berhasil / ditolak) pada Tahap 9.
class ScanResultPage extends StatelessWidget {
  const ScanResultPage({super.key, required this.isSuccess});

  final bool isSuccess;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Hasil Scan')),
      body: Center(
        child: Text(isSuccess ? 'Check-in Berhasil!' : 'Check-in Ditolak'),
      ),
    );
  }
}
