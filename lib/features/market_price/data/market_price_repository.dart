import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/market_price_model.dart';

class MarketPriceRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference get _pricesRef => _firestore.collection('market_prices');

  // Stream all market prices ordered by latest update
  Stream<List<MarketPriceModel>> getMarketPricesStream() {
    return _pricesRef.orderBy('updatedAt', descending: true).snapshots().map((
      snapshot,
    ) {
      return snapshot.docs.map((doc) {
        return MarketPriceModel.fromMap(
          doc.data() as Map<String, dynamic>,
          doc.id,
        );
      }).toList();
    });
  }

  // Add or update a crop market price (Admin only)
  Future<void> addMarketPrice(MarketPriceModel priceModel) async {
    try {
      final docRef = priceModel.id.isEmpty
          ? _pricesRef.doc()
          : _pricesRef.doc(priceModel.id);

      final dataToSave = MarketPriceModel(
        id: docRef.id,
        cropNameBn: priceModel.cropNameBn,
        cropNameEn: priceModel.cropNameEn,
        category: priceModel.category,
        pricePerKg: priceModel.pricePerKg,
        previousPricePerKg: priceModel.previousPricePerKg,
        zilla: priceModel.zilla,
        upazila: priceModel.upazila,
        bazarName: priceModel.bazarName,
        sellingAdviceBn: priceModel.sellingAdviceBn,
        sellingAdviceEn: priceModel.sellingAdviceEn,
        updatedAt: DateTime.now(),
        updatedBy: priceModel.updatedBy,
      );

      await docRef.set(dataToSave.toMap());
    } catch (e) {
      throw Exception('বাজারদর সংরক্ষণ করতে সমস্যা হয়েছে: $e');
    }
  }

  // Delete a market price entry (Admin only)
  Future<void> deleteMarketPrice(String id) async {
    try {
      await _pricesRef.doc(id).delete();
    } catch (e) {
      throw Exception('তথ্য মুছতে সমস্যা হয়েছে: $e');
    }
  }
}
