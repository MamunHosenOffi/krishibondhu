import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/analytics_summary_model.dart';

class AnalyticsService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  static Future<AnalyticsSummary> loadUserSummary(String uid) async {
    int activeCrops = 0;
    int harvestedCrops = 0;
    double totalExpense = 0;
    double totalRevenue = 0;
    int pendingTasks = 0;
    int completedTasks = 0;
    int lowStockItems = 0;
    final Map<String, double> expenseByCategory = {};
    final Map<String, double> profitByCategory = {};

    // ১. ফসল (farmer_crops)
    try {
      final cropsSnap = await _db
          .collection('farmer_crops')
          .where('userId', isEqualTo: uid)
          .get();

      for (final doc in cropsSnap.docs) {
        final data = doc.data();
        final status = (data['status'] ?? 'active').toString().toLowerCase();
        if (status == 'harvested' ||
            status == 'completed' ||
            status == 'সংগৃহীত') {
          harvestedCrops++;
        } else {
          activeCrops++;
        }
      }
    } catch (_) {}

    // ২. খরচ, আয় ও লাভ (farmer_expenses)
    try {
      final expSnap = await _db
          .collection('farmer_expenses')
          .where('userId', isEqualTo: uid)
          .get();

      for (final doc in expSnap.docs) {
        final data = doc.data();
        final cropName = (data['cropName'] ?? 'অন্যান্য').toString().trim();
        final expense = _toDouble(data['totalExpense']);
        final profit = _toDouble(data['netProfit']);
        final revenue = _toDouble(data['totalRevenue'] ?? (expense + profit));

        totalExpense += expense;
        totalRevenue += revenue;

        final key = cropName.isEmpty ? 'অন্যান্য' : cropName;
        expenseByCategory[key] = (expenseByCategory[key] ?? 0) + expense;
        if (profit > 0) {
          profitByCategory[key] = (profitByCategory[key] ?? 0) + profit;
        }
      }
    } catch (_) {}

    // ৩. কাজের রিমাইন্ডার (farmer_reminders)
    try {
      final taskSnap = await _db
          .collection('farmer_reminders')
          .where('userId', isEqualTo: uid)
          .get();

      for (final doc in taskSnap.docs) {
        final data = doc.data();
        if (data['isCompleted'] == true) {
          completedTasks++;
        } else {
          pendingTasks++;
        }
      }
    } catch (_) {}

    // ৪. মজুদ / ইনভেন্টরি (farmer_inventory)
    try {
      final invSnap = await _db
          .collection('farmer_inventory')
          .where('userId', isEqualTo: uid)
          .get();

      for (final doc in invSnap.docs) {
        final data = doc.data();
        final qty = _toDouble(data['quantity']);
        final minQty = _toDouble(data['minQuantity'] ?? 5);
        if (qty <= minQty) {
          lowStockItems++;
        }
      }
    } catch (_) {}

    return AnalyticsSummary(
      activeCropsCount: activeCrops,
      harvestedCropsCount: harvestedCrops,
      totalExpense: totalExpense,
      totalRevenue: totalRevenue,
      netProfit: totalRevenue - totalExpense,
      pendingTasksCount: pendingTasks,
      completedTasksCount: completedTasks,
      lowStockItemsCount: lowStockItems,
      expenseByCategory: expenseByCategory,
      profitByCategory: profitByCategory,
    );
  }

  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '0') ?? 0;
  }
}
