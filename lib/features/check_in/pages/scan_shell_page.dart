import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/top_segment_tabs.dart';

/// Halaman induk menu Scan dengan tab atas: Scan QR, Riwayat, Trainer, Booking.
class ScanShellPage extends StatefulWidget {
  const ScanShellPage({super.key});

  @override
  State<ScanShellPage> createState() => _ScanShellPageState();
}

class _ScanShellPageState extends State<ScanShellPage> {
  int _selectedTab = 0;

  static const _tabs = ['Scan QR', 'Riwayat', 'Trainer', 'Booking'];
  static const _titles = [
    'Scan QR Check-in',
    'Riwayat Check-in',
    'Data Trainer',
    'Booking Trainer',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _titles[_selectedTab],
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              TopSegmentTabs(
                tabs: _tabs,
                selectedIndex: _selectedTab,
                onChanged: (index) => setState(() => _selectedTab = index),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: IndexedStack(
                  index: _selectedTab,
                  children: const [
                    _ScanSubPlaceholder(
                      text:
                          'Pemindai QR & input ID manual akan aktif pada Tahap 9.',
                    ),
                    _ScanSubPlaceholder(
                      text:
                          'Riwayat kunjungan member akan dimuat pada Tahap 10.',
                    ),
                    _ScanSubPlaceholder(
                      text: 'Data trainer akan dimuat pada Tahap 11.',
                    ),
                    _ScanSubPlaceholder(
                      text:
                          'Jadwal booking trainer akan dimuat pada Tahap 11.',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScanSubPlaceholder extends StatelessWidget {
  const _ScanSubPlaceholder({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(color: AppColors.textSecondary),
      ),
    );
  }
}
