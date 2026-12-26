import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/providers/supabase_provider.dart';
import '../data/report_models.dart';
import '../data/reports_repository.dart';

class ReportPeriodNotifier extends Notifier<ReportPeriod> {
  @override
  ReportPeriod build() => ReportPeriod.thisMonth;

  void setPeriod(ReportPeriod period) => state = period;
}

final reportPeriodProvider = NotifierProvider<ReportPeriodNotifier, ReportPeriod>(
  ReportPeriodNotifier.new,
);

final reportsRepositoryProvider = Provider<ReportsRepository?>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) return null;
  return ReportsRepository(client);
});

final reportSummaryProvider = FutureProvider<ReportSummary>((ref) async {
  final period = ref.watch(reportPeriodProvider);
  final repo = ref.watch(reportsRepositoryProvider);
  if (repo == null) return ReportSummary.empty(period);
  return repo.fetchReport(period);
});
