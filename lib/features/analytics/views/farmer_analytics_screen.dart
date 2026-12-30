import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../authentication/models/user_model.dart';
import '../models/analytics_summary_model.dart';
import '../services/analytics_service.dart';

class FarmerAnalyticsScreen extends StatefulWidget {
  final ValueNotifier<bool> isBanglaNotifier;
  final UserModel user;

  const FarmerAnalyticsScreen({
    super.key,
    required this.isBanglaNotifier,
    required this.user,
  });

  @override
  State<FarmerAnalyticsScreen> createState() => _FarmerAnalyticsScreenState();
}

class _FarmerAnalyticsScreenState extends State<FarmerAnalyticsScreen> {
  AnalyticsSummary _summary = AnalyticsSummary.empty;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final data = await AnalyticsService.loadUserSummary(widget.user.uid);
    if (!mounted) return;
    setState(() {
      _summary = data;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: widget.isBanglaNotifier,
      builder: (context, isBn, _) {
        final isProfit = _summary.netProfit >= 0;

        final allCropNames = <String>{
          ..._summary.expenseByCategory.keys,
          ..._summary.profitByCategory.keys,
        }.toList();

        allCropNames.sort((a, b) {
          final totalA =
              (_summary.expenseByCategory[a] ?? 0) +
              (_summary.profitByCategory[a] ?? 0);
          final totalB =
              (_summary.expenseByCategory[b] ?? 0) +
              (_summary.profitByCategory[b] ?? 0);
          return totalB.compareTo(totalA);
        });

        double maxCombined = 1;
        for (final crop in allCropNames) {
          final total =
              (_summary.expenseByCategory[crop] ?? 0) +
              (_summary.profitByCategory[crop] ?? 0);
          if (total > maxCombined) maxCombined = total;
        }

        return Scaffold(
          backgroundColor: const Color(0xFFF6F9F7),
          appBar: AppBar(
            backgroundColor: AppColors.primaryGreen,
            foregroundColor: Colors.white,
            title: Text(
              isBn ? 'খামার বিশ্লেষণ ড্যাশবোর্ড' : 'Farm Analytics',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh),
                tooltip: isBn ? 'রিফ্রেশ' : 'Refresh',
                onPressed: _loadData,
              ),
            ],
          ),
          body: _isLoading
              ? const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.primaryGreen,
                  ),
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 960),
                    child: RefreshIndicator(
                      color: AppColors.primaryGreen,
                      onRefresh: _loadData,
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: isProfit
                                    ? [
                                        const Color(0xFF14532D),
                                        const Color(0xFF15803D),
                                      ]
                                    : [
                                        const Color(0xFF991B1B),
                                        const Color(0xFFDC2626),
                                      ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: [
                                BoxShadow(
                                  color: (isProfit ? Colors.green : Colors.red)
                                      .withValues(alpha: 0.25),
                                  blurRadius: 12,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isBn
                                      ? (isProfit
                                            ? 'নিট লাভ (মোট)'
                                            : 'নিট ক্ষতি (মোট)')
                                      : (isProfit ? 'Net Profit' : 'Net Loss'),
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 13.5,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '৳ ${_summary.netProfit.abs().toStringAsFixed(0)}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 30,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _coloredMoneyBox(
                                        label: isBn
                                            ? 'মোট আয়'
                                            : 'Total Revenue',
                                        value:
                                            '৳ ${_summary.totalRevenue.toStringAsFixed(0)}',
                                        icon: Icons.trending_up_rounded,
                                        bgColor: const Color(0xFFDCFCE7),
                                        accentColor: const Color(0xFF15803D),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: _coloredMoneyBox(
                                        label: isBn
                                            ? 'মোট খরচ'
                                            : 'Total Expense',
                                        value:
                                            '৳ ${_summary.totalExpense.toStringAsFixed(0)}',
                                        icon: Icons.trending_down_rounded,
                                        bgColor: const Color(0xFFFEE2E2),
                                        accentColor: const Color(0xFFDC2626),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          Text(
                            isBn ? 'খামারের সারসংক্ষেপ' : 'Farm Overview',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: _statCard(
                                  icon: Icons.eco,
                                  color: const Color(0xFF15803D),
                                  bg: const Color(0xFFF0FDF4),
                                  title: isBn ? 'চলমান ফসল' : 'Active Crops',
                                  value: '${_summary.activeCropsCount}',
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _statCard(
                                  icon: Icons.agriculture,
                                  color: const Color(0xFF0F766E),
                                  bg: const Color(0xFFF0FDFA),
                                  title: isBn ? 'সংগৃহীত ফসল' : 'Harvested',
                                  value: '${_summary.harvestedCropsCount}',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: _statCard(
                                  icon: Icons.pending_actions,
                                  color: const Color(0xFFB45309),
                                  bg: const Color(0xFFFFFBEB),
                                  title: isBn ? 'বাকি কাজ' : 'Pending Tasks',
                                  value: '${_summary.pendingTasksCount}',
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _statCard(
                                  icon: Icons.inventory_2_outlined,
                                  color: _summary.lowStockItemsCount > 0
                                      ? const Color(0xFFDC2626)
                                      : const Color(0xFF4F46E5),
                                  bg: _summary.lowStockItemsCount > 0
                                      ? const Color(0xFFFEF2F2)
                                      : const Color(0xFFEEF2FF),
                                  title: isBn ? 'কম মজুদ' : 'Low Stock',
                                  value: '${_summary.lowStockItemsCount}',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),

                          Text(
                            isBn
                                ? 'ফসলভিত্তিক খরচ ও লাভ (তুলনা)'
                                : 'Crop-wise Expense & Profit',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 10),
                          if (allCropNames.isEmpty)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: Colors.grey.shade200),
                              ),
                              child: Text(
                                isBn
                                    ? 'এখনো কোনো খরচ বা লাভের হিসাব যুক্ত করা হয়নি। খরচ ও লাভ হিসাব মডিউল থেকে এন্ট্রি দিলে এখানে গ্রাফ দেখা যাবে।'
                                    : 'No crop expense or profit records found yet. Add entries in Expense Calculator.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 13,
                                ),
                              ),
                            )
                          else
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.grey.shade200),
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      _legendDot(
                                        color: const Color(0xFFEF4444),
                                        label: isBn
                                            ? 'খরচ (Expense)'
                                            : 'Expense',
                                      ),
                                      const SizedBox(width: 20),
                                      _legendDot(
                                        color: const Color(0xFF16A34A),
                                        label: isBn ? 'লাভ (Profit)' : 'Profit',
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  ...allCropNames.map((crop) {
                                    final expense =
                                        _summary.expenseByCategory[crop] ?? 0;
                                    final profit =
                                        _summary.profitByCategory[crop] ?? 0;
                                    return _stackedHorizontalBarRow(
                                      cropName: crop,
                                      expense: expense,
                                      profit: profit,
                                      maxCombined: maxCombined,
                                      isBn: isBn,
                                    );
                                  }),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
        );
      },
    );
  }

  Widget _stackedHorizontalBarRow({
    required String cropName,
    required double expense,
    required double profit,
    required double maxCombined,
    required bool isBn,
  }) {
    final total = expense + profit;
    final barFillFraction = (total / maxCombined).clamp(0.0, 1.0);
    final expenseFlex = total > 0 ? ((expense / total) * 1000).round() : 0;
    final profitFlex = total > 0 ? ((profit / total) * 1000).round() : 0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  cropName,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
              Text(
                '${isBn ? 'খরচ' : 'Exp'}: ৳${expense.toStringAsFixed(0)}',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: Color(0xFFDC2626),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${isBn ? 'লাভ' : 'Prof'}: ৳${profit.toStringAsFixed(0)}',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: Color(0xFF15803D),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          LayoutBuilder(
            builder: (context, constraints) {
              final activeWidth = constraints.maxWidth * barFillFraction;
              return Container(
                width: double.infinity,
                height: 22,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.centerLeft,
                child: activeWidth <= 0
                    ? const SizedBox.shrink()
                    : ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: SizedBox(
                          width: activeWidth,
                          height: 22,
                          child: Row(
                            children: [
                              if (expenseFlex > 0)
                                Expanded(
                                  flex: expenseFlex,
                                  child: Container(
                                    color: const Color(0xFFEF4444),
                                  ),
                                ),
                              if (profitFlex > 0)
                                Expanded(
                                  flex: profitFlex,
                                  child: Container(
                                    color: const Color(0xFF16A34A),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _legendDot({required Color color, required String label}) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFF334155),
          ),
        ),
      ],
    );
  }

  Widget _coloredMoneyBox({
    required String label,
    required String value,
    required IconData icon,
    required Color bgColor,
    required Color accentColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: accentColor, size: 17),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: accentColor.withValues(alpha: 0.85),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  value,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: accentColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard({
    required IconData icon,
    required Color color,
    required Color bg,
    required String title,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                Text(
                  title,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade800,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
