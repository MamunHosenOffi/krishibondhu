import 'package:cloud_firestore/cloud_firestore.dart';

class ExpenseRecordModel {
  final String id;
  final String userId;
  final String cropName;
  final String landUnit;
  final double landArea;
  final double seedCost;
  final double fertilizerCost;
  final double laborCost;
  final double irrigationCost;
  final double otherCost;
  final double salesIncome;
  final DateTime? createdAt;

  const ExpenseRecordModel({
    required this.id,
    required this.userId,
    required this.cropName,
    required this.landUnit,
    required this.landArea,
    required this.seedCost,
    required this.fertilizerCost,
    required this.laborCost,
    required this.irrigationCost,
    required this.otherCost,
    required this.salesIncome,
    this.createdAt,
  });

  double get totalExpense =>
      seedCost + fertilizerCost + laborCost + irrigationCost + otherCost;

  double get netProfit => salesIncome - totalExpense;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'cropName': cropName,
      'landUnit': landUnit,
      'landArea': landArea,
      'seedCost': seedCost,
      'fertilizerCost': fertilizerCost,
      'laborCost': laborCost,
      'irrigationCost': irrigationCost,
      'otherCost': otherCost,
      'totalExpense': totalExpense,
      'salesIncome': salesIncome,
      'netProfit': netProfit,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
    };
  }

  factory ExpenseRecordModel.fromDoc(DocumentSnapshot doc) {
    final rawData = doc.data();
    final d = rawData is Map<String, dynamic> ? rawData : <String, dynamic>{};
    double numVal(String key) => (d[key] as num?)?.toDouble() ?? 0.0;

    final rawDate = d['createdAt'];
    DateTime? parsedDate;
    if (rawDate is Timestamp) {
      parsedDate = rawDate.toDate();
    } else if (rawDate != null) {
      parsedDate = DateTime.tryParse(rawDate.toString());
    }

    return ExpenseRecordModel(
      id: doc.id,
      userId: (d['userId'] ?? '').toString(),
      cropName: (d['cropName'] ?? '').toString(),
      landUnit: (d['landUnit'] ?? 'Decimal').toString(),
      landArea: numVal('landArea'),
      seedCost: numVal('seedCost'),
      fertilizerCost: numVal('fertilizerCost'),
      laborCost: numVal('laborCost'),
      irrigationCost: numVal('irrigationCost'),
      otherCost: numVal('otherCost'),
      salesIncome: numVal('salesIncome'),
      createdAt: parsedDate,
    );
  }
}
