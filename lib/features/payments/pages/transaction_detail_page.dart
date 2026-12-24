import 'package:flutter/material.dart';

/// Halaman Detail Transaksi (implementasi lengkap pada Tahap 7A & 7B).
class TransactionDetailPage extends StatelessWidget {
  const TransactionDetailPage({super.key, required this.paymentId});

  final String paymentId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Transaksi')),
      body: Center(child: Text('Detail transaksi ID: $paymentId')),
    );
  }
}
