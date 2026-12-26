import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../../members/data/member_models.dart';
import '../../members/providers/members_provider.dart';
import '../../membership_plans/data/membership_plan_model.dart';
import '../../membership_plans/providers/membership_plans_provider.dart';
import '../../payments/providers/payments_provider.dart';
import '../providers/memberships_provider.dart';

/// Modal untuk membuat/memperpanjang membership beserta transaksi pembayarannya.
Future<void> showCreateMembershipSheet(
  BuildContext context,
  WidgetRef ref, {
  String? preselectedMemberId,
  String title = 'Buat / Perpanjang Membership',
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _CreateMembershipSheet(
      preselectedMemberId: preselectedMemberId,
      title: title,
    ),
  );
}

class _CreateMembershipSheet extends ConsumerStatefulWidget {
  const _CreateMembershipSheet({
    this.preselectedMemberId,
    required this.title,
  });

  final String? preselectedMemberId;
  final String title;

  @override
  ConsumerState<_CreateMembershipSheet> createState() =>
      _CreateMembershipSheetState();
}

class _CreateMembershipSheetState
    extends ConsumerState<_CreateMembershipSheet> {
  String? _selectedMemberId;
  String? _selectedPlanId;
  String _method = 'cash';
  final _referenceController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _selectedMemberId = widget.preselectedMemberId;
  }

  @override
  void dispose() {
    _referenceController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_selectedMemberId == null || _selectedPlanId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih member dan paket terlebih dahulu.')),
      );
      return;
    }

    final repo = ref.read(membershipsRepositoryProvider);
    if (repo == null) return;

    setState(() => _isSubmitting = true);
    try {
      final result = await repo.createMembershipWithPayment(
        memberId: _selectedMemberId!,
        planId: _selectedPlanId!,
        method: _method,
        reference: _method == 'cash' ? _referenceController.text : null,
      );

      ref.invalidate(membershipsListProvider);
      ref.invalidate(paymentsListProvider);
      ref.invalidate(membersListProvider);
      ref.invalidate(dashboardSummaryProvider);
      ref.invalidate(memberDetailProvider(_selectedMemberId!));

      if (!mounted) return;
      Navigator.of(context).pop();
      if (result.midtransWarning != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result.midtransWarning!)),
        );
      }
      context.push('/transaksi/detail/${result.paymentId}');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membuat transaksi: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final membersAsync = ref.watch(membersListProvider);
    final membershipsAsync = ref.watch(membershipsListProvider);
    final plansAsync = ref.watch(activeMembershipPlansProvider);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final allMemberships = membershipsAsync.asData?.value ?? const [];
    final blockedMemberIds = allMemberships
        .where((m) => m.isCurrentlyActive || m.status == 'pending_payment')
        .map((m) => m.memberId)
        .toSet();

    final members = (membersAsync.asData?.value ?? const <MemberListItem>[])
        .where((m) => m.isActive)
        .toList();
    final plans = plansAsync.asData?.value ?? const <MembershipPlan>[];
    final isSelectedMemberBlocked =
        _selectedMemberId != null &&
        blockedMemberIds.contains(_selectedMemberId);

    if (_selectedPlanId == null && plans.isNotEmpty) {
      _selectedPlanId = plans.first.id;
    }
    final selectedPlan = plans
        .where((p) => p.id == _selectedPlanId)
        .firstOrNull;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Pilih Member',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue:
                    members.any((m) => m.id == _selectedMemberId)
                        ? _selectedMemberId
                        : null,
                dropdownColor: AppColors.card,
                hint: const Text('Pilih member aktif'),
                items: members
                    .map(
                      (m) => DropdownMenuItem(
                        value: m.id,
                        enabled: !blockedMemberIds.contains(m.id),
                        child: Text(
                          blockedMemberIds.contains(m.id)
                              ? '${m.name} (${m.code}) - Sudah punya paket'
                              : '${m.name} (${m.code})',
                          style: TextStyle(
                            color: blockedMemberIds.contains(m.id)
                                ? AppColors.textSecondary
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: widget.preselectedMemberId != null
                    ? null
                    : (val) => setState(() => _selectedMemberId = val),
              ),
              const SizedBox(height: 14),
              const Text(
                'Pilih Paket Membership',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue:
                    plans.any((p) => p.id == _selectedPlanId)
                        ? _selectedPlanId
                        : null,
                dropdownColor: AppColors.card,
                hint: const Text('Pilih paket'),
                items: plans
                    .map(
                      (p) => DropdownMenuItem(
                        value: p.id,
                        child: Text(
                          '${p.name} (${p.durationDays} hr) · ${CurrencyFormatter.format(p.price)}',
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (val) => setState(() => _selectedPlanId = val),
              ),
              if (selectedPlan != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Durasi ${selectedPlan.durationDays} hari',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        CurrencyFormatter.format(selectedPlan.price),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.accentCyan,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),
              const Text(
                'Metode Pembayaran',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _MethodChip(
                      label: 'Tunai',
                      icon: Icons.payments_outlined,
                      selected: _method == 'cash',
                      onTap: () => setState(() => _method = 'cash'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MethodChip(
                      label: 'Midtrans Sandbox',
                      icon: Icons.qr_code_2_rounded,
                      selected: _method == 'midtrans',
                      onTap: () => setState(() => _method = 'midtrans'),
                    ),
                  ),
                ],
              ),
              if (_method == 'cash') ...[
                const SizedBox(height: 14),
                TextFormField(
                  controller: _referenceController,
                  decoration: const InputDecoration(
                    labelText: 'No. Referensi / Catatan (opsional)',
                    hintText: 'Contoh: TUNAI-001',
                  ),
                ),
              ],
              if (isSelectedMemberBlocked) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.danger),
                  ),
                  child: const Text(
                    'Member ini masih memiliki paket aktif atau pembayaran tertunda. Tidak dapat memilih paket lain sekaligus.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              ElevatedButton(
                style: ElevatedButton.styleFrom(shape: const StadiumBorder()),
                onPressed: (_isSubmitting || isSelectedMemberBlocked)
                    ? null
                    : _submit,
                child: Text(
                  _isSubmitting
                      ? 'Memproses...'
                      : (_method == 'midtrans'
                          ? 'Buat Transaksi Midtrans'
                          : 'Buat Transaksi Tunai'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MethodChip extends StatelessWidget {
  const _MethodChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primaryButton.withValues(alpha: 0.16)
              : AppColors.background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primaryButton : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: selected ? AppColors.primaryButton : AppColors.accentCyan,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? AppColors.primaryButton
                      : AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
