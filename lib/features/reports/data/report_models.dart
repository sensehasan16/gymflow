enum ReportPeriod {
  thisMonth('Bulan Ini'),
  threeMonths('3 Bulan'),
  thisYear('Tahun Ini');

  const ReportPeriod(this.label);
  final String label;
}

class RevenueBucket {
  const RevenueBucket({
    required this.label,
    required this.amount,
  });

  final String label;
  final int amount;
}

class PlanDistributionItem {
  const PlanDistributionItem({
    required this.planName,
    required this.count,
    required this.percentage,
  });

  final String planName;
  final int count;
  final double percentage;
}

class ReportSummary {
  const ReportSummary({
    required this.periodLabel,
    required this.totalRevenue,
    required this.trainerRevenue,
    required this.trainerPaidCount,
    required this.totalCheckIns,
    required this.avgCheckInsPerDay,
    required this.newMembersCount,
    required this.activeMembersCount,
    required this.expiredMembersCount,
    required this.paidCount,
    required this.pendingCount,
    required this.rejectedCount,
    required this.cancelledCount,
    required this.revenueBuckets,
    required this.planDistribution,
  });

  final String periodLabel;
  final int totalRevenue;
  final int trainerRevenue;
  final int trainerPaidCount;
  final int totalCheckIns;
  final double avgCheckInsPerDay;
  final int newMembersCount;
  final int activeMembersCount;
  final int expiredMembersCount;
  final int paidCount;
  final int pendingCount;
  final int rejectedCount;
  final int cancelledCount;
  final List<RevenueBucket> revenueBuckets;
  final List<PlanDistributionItem> planDistribution;

  factory ReportSummary.empty(ReportPeriod period) => ReportSummary(
        periodLabel: period.label,
        totalRevenue: 0,
        trainerRevenue: 0,
        trainerPaidCount: 0,
        totalCheckIns: 0,
        avgCheckInsPerDay: 0,
        newMembersCount: 0,
        activeMembersCount: 0,
        expiredMembersCount: 0,
        paidCount: 0,
        pendingCount: 0,
        rejectedCount: 0,
        cancelledCount: 0,
        revenueBuckets: const [],
        planDistribution: const [],
      );
}
