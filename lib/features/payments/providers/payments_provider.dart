import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/providers/supabase_provider.dart';
import '../data/payment_models.dart';
import '../data/payments_repository.dart';

class PaymentStatusFilterNotifier extends Notifier<String> {
  @override
  String build() => 'Semua';

  void setFilter(String value) => state = value;
}

final paymentStatusFilterProvider =
    NotifierProvider<PaymentStatusFilterNotifier, String>(
  PaymentStatusFilterNotifier.new,
);

final paymentsRepositoryProvider = Provider<PaymentsRepository?>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) return null;
  return PaymentsRepository(client);
});

final paymentsListProvider = FutureProvider<List<PaymentRecord>>((ref) async {
  final repo = ref.watch(paymentsRepositoryProvider);
  if (repo == null) return const [];
  return repo.fetchPayments();
});

final paymentDetailProvider = FutureProvider.family<PaymentRecord, String>((
  ref,
  paymentId,
) async {
  final repo = ref.watch(paymentsRepositoryProvider);
  if (repo == null) {
    throw StateError('Konfigurasi Supabase belum diisi.');
  }
  return repo.fetchPaymentDetail(paymentId);
});
