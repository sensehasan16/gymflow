import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/top_segment_tabs.dart';
import '../../dashboard/providers/dashboard_provider.dart';

/// Halaman induk menu Transaksi dengan tab atas: Transaksi, Membership, Paket.
/// Posisi tab tersimpan di [transactionsTabIndexProvider] saat berpindah menu.
class TransactionsShellPage extends ConsumerWidget {
  const TransactionsShellPage({super.key});

  static const _tabs = ['Transaksi', 'Membership', 'Paket'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedTab = ref.watch(transactionsTabIndexProvider);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _tabs[selectedTab],
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              TopSegmentTabs(
                tabs: _tabs,
                selectedIndex: selectedTab,
                onChanged: (index) => ref
                    .read(transactionsTabIndexProvider.notifier)
                    .setIndex(index),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: IndexedStack(
                  index: selectedTab,
                  children: const [
                    _SubPlaceholder(
                      text:
                          'Daftar pembayaran tunai & Midtrans akan dimuat pada Tahap 7.',
                    ),
                    _SubPlaceholder(
                      text:
                          'Daftar & perpanjangan membership akan dimuat pada Tahap 6.',
                    ),
                    _SubPlaceholder(
                      text:
                          'Daftar paket membership akan dimuat pada Tahap 6.',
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

class _SubPlaceholder extends StatelessWidget {
  const _SubPlaceholder({required this.text});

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
