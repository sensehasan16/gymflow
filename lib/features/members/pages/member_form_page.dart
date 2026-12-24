import 'package:flutter/material.dart';

/// Form tambah/edit member (implementasi lengkap pada Tahap 5).
class MemberFormPage extends StatelessWidget {
  const MemberFormPage({super.key, this.memberId});

  final String? memberId;

  @override
  Widget build(BuildContext context) {
    final isEdit = memberId != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Ubah Member' : 'Tambah Member Baru'),
      ),
      body: Center(
        child: Text(
          isEdit ? 'Mode ubah member: $memberId' : 'Mode tambah member baru',
        ),
      ),
    );
  }
}
