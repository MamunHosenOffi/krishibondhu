import 'package:cloud_firestore/cloud_firestore.dart';

class InventoryItemModel {
  final String id;
  final String userId;
  final String name;
  final String category; // Seed, Fertilizer, Pesticide, Equipment, Harvest
  final double quantity;
  final double maxCapacity; // Stacked bar-এর মোট ক্ষমতা (সর্বোচ্চ মজুদ)
  final String unit; // Kg, Gram, Liter, Bag, Piece
  final double lowStockThreshold;
  final String notes;
  final DateTime? updatedAt;

  const InventoryItemModel({
    required this.id,
    required this.userId,
    required this.name,
    required this.category,
    required this.quantity,
    required this.maxCapacity,
    required this.unit,
    this.lowStockThreshold = 5.0,
    this.notes = '',
    this.updatedAt,
  });

  bool get isLowStock => quantity <= lowStockThreshold;
  bool get isOutOfStock => quantity <= 0;

  double get stockRatio {
    final cap = maxCapacity > 0 ? maxCapacity : (quantity > 0 ? quantity : 1.0);
    return (quantity / cap).clamp(0.0, 1.0);
  }

  double get thresholdRatio {
    final cap = maxCapacity > 0 ? maxCapacity : (quantity > 0 ? quantity : 1.0);
    return (lowStockThreshold / cap).clamp(0.0, 1.0);
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'name': name,
      'category': category,
      'quantity': quantity,
      'maxCapacity': maxCapacity < quantity ? quantity : maxCapacity,
      'unit': unit,
      'lowStockThreshold': lowStockThreshold,
      'notes': notes,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  factory InventoryItemModel.fromDoc(DocumentSnapshot doc) {
    final raw = doc.data();
    final d = raw is Map<String, dynamic> ? raw : <String, dynamic>{};

    double toDouble(dynamic v, double fallback) {
      if (v is num) return v.toDouble();
      return double.tryParse(v?.toString() ?? '') ?? fallback;
    }

    final qty = toDouble(d['quantity'], 0.0);
    final rawMax = toDouble(d['maxCapacity'], qty > 0 ? qty : 10.0);

    final rawDate = d['updatedAt'];
    DateTime? parsedDate;
    if (rawDate is Timestamp) {
      parsedDate = rawDate.toDate();
    } else if (rawDate != null) {
      parsedDate = DateTime.tryParse(rawDate.toString());
    }

    return InventoryItemModel(
      id: doc.id,
      userId: (d['userId'] ?? '').toString(),
      name: (d['name'] ?? '').toString(),
      category: (d['category'] ?? 'Seed').toString(),
      quantity: qty,
      maxCapacity: rawMax < qty ? qty : rawMax,
      unit: (d['unit'] ?? 'Kg').toString(),
      lowStockThreshold: toDouble(d['lowStockThreshold'], 5.0),
      notes: (d['notes'] ?? '').toString(),
      updatedAt: parsedDate,
    );
  }
}
