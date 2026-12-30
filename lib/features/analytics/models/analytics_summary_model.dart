class AnalyticsSummary {
  final int activeCropsCount;
  final int harvestedCropsCount;
  final double totalExpense;
  final double totalRevenue;
  final double netProfit;
  final int pendingTasksCount;
  final int completedTasksCount;
  final int lowStockItemsCount;
  final Map<String, double> expenseByCategory;
  final Map<String, double> profitByCategory;

  const AnalyticsSummary({
    required this.activeCropsCount,
    required this.harvestedCropsCount,
    required this.totalExpense,
    required this.totalRevenue,
    required this.netProfit,
    required this.pendingTasksCount,
    required this.completedTasksCount,
    required this.lowStockItemsCount,
    required this.expenseByCategory,
    required this.profitByCategory,
  });

  double get profitMarginPercent {
    if (totalRevenue <= 0) return 0;
    return ((netProfit / totalRevenue) * 100).clamp(-100, 100);
  }

  static const AnalyticsSummary empty = AnalyticsSummary(
    activeCropsCount: 0,
    harvestedCropsCount: 0,
    totalExpense: 0,
    totalRevenue: 0,
    netProfit: 0,
    pendingTasksCount: 0,
    completedTasksCount: 0,
    lowStockItemsCount: 0,
    expenseByCategory: {},
    profitByCategory: {},
  );
}
