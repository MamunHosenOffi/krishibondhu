import 'package:cloud_firestore/cloud_firestore.dart';

class MarketPriceModel {
  final String id;
  final String cropNameBn;
  final String cropNameEn;
  final String category; // e.g., Grain, Vegetable, Spice, Fruit
  final double pricePerKg;
  final double previousPricePerKg;
  final String zilla;
  final String upazila;
  final String bazarName;
  final String sellingAdviceBn;
  final String sellingAdviceEn;
  final DateTime updatedAt;
  final String updatedBy;

  MarketPriceModel({
    required this.id,
    required this.cropNameBn,
    required this.cropNameEn,
    required this.category,
    required this.pricePerKg,
    required this.previousPricePerKg,
    required this.zilla,
    required this.upazila,
    required this.bazarName,
    required this.sellingAdviceBn,
    required this.sellingAdviceEn,
    required this.updatedAt,
    required this.updatedBy,
  });

  double get pricePerMaund => pricePerKg * 40; // ১ মণ = ৪০ কেজি
  double get priceDifference => pricePerKg - previousPricePerKg;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'cropNameBn': cropNameBn,
      'cropNameEn': cropNameEn,
      'category': category,
      'pricePerKg': pricePerKg,
      'previousPricePerKg': previousPricePerKg,
      'zilla': zilla,
      'upazila': upazila,
      'bazarName': bazarName,
      'sellingAdviceBn': sellingAdviceBn,
      'sellingAdviceEn': sellingAdviceEn,
      'updatedAt': Timestamp.fromDate(updatedAt),
      'updatedBy': updatedBy,
    };
  }

  factory MarketPriceModel.fromMap(Map<String, dynamic> map, String docId) {
    return MarketPriceModel(
      id: docId,
      cropNameBn: map['cropNameBn'] ?? '',
      cropNameEn: map['cropNameEn'] ?? '',
      category: map['category'] ?? 'Grain',
      pricePerKg: (map['pricePerKg'] ?? 0).toDouble(),
      previousPricePerKg: (map['previousPricePerKg'] ?? 0).toDouble(),
      zilla: map['zilla'] ?? '',
      upazila: map['upazila'] ?? '',
      bazarName: map['bazarName'] ?? '',
      sellingAdviceBn: map['sellingAdviceBn'] ?? '',
      sellingAdviceEn: map['sellingAdviceEn'] ?? '',
      updatedAt: map['updatedAt'] is Timestamp
          ? (map['updatedAt'] as Timestamp).toDate()
          : DateTime.now(),
      updatedBy: map['updatedBy'] ?? 'Admin',
    );
  }
}
