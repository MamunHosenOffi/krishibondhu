import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/inventory_item_model.dart';

class InventoryRepository {
  InventoryRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference get _collection =>
      _firestore.collection('farmer_inventory');

  Stream<List<InventoryItemModel>> watchUserInventory(String userId) {
    return _collection.where('userId', isEqualTo: userId).snapshots().map((
      snapshot,
    ) {
      final items = snapshot.docs
          .map((doc) => InventoryItemModel.fromDoc(doc))
          .toList();

      // Out of stock & Low stock items first, then alphabetical
      items.sort((a, b) {
        if (a.isLowStock != b.isLowStock) {
          return a.isLowStock ? -1 : 1;
        }
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
      return items;
    });
  }

  Future<void> addItem(InventoryItemModel item) async {
    await _collection.add(item.toMap());
  }

  Future<void> adjustQuantity({
    required InventoryItemModel item,
    required double newQuantity,
    String? newNote,
  }) async {
    final safeQty = newQuantity < 0 ? 0.0 : newQuantity;
    final newMax = safeQty > item.maxCapacity ? safeQty : item.maxCapacity;

    final data = <String, dynamic>{
      'name': item.name, // Keeps Firestore rule validation satisfied
      'quantity': safeQty,
      'maxCapacity': newMax,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (newNote != null && newNote.isNotEmpty) {
      data['notes'] = newNote;
    }

    await _collection.doc(item.id).update(data);
  }

  Future<void> deleteItem(String id) async {
    await _collection.doc(id).delete();
  }
}
