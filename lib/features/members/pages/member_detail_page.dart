import 'package:flutter/material.dart';

/// Halaman Detail Member beserta kartu QR (implementasi lengkap pada Tahap 5 & 8).
class MemberDetailPage extends StatelessWidget {
  const MemberDetailPage({super.key, required this.memberId});

  final String memberId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Member')),
      body: Center(child: Text('Detail member ID: $memberId')),
    );
  }
}
