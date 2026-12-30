import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/expense_record_model.dart';

class ExpenseRepository {
  ExpenseRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference get _collection =>
      _firestore.collection('farmer_expenses');

  Stream<List<ExpenseRecordModel>> watchUserExpenses(String userId) {
    return _collection.where('userId', isEqualTo: userId).snapshots().map((
      snapshot,
    ) {
      final records = snapshot.docs
          .map((doc) => ExpenseRecordModel.fromDoc(doc))
          .toList();

      records.sort((a, b) {
        final aTime = a.createdAt?.millisecondsSinceEpoch ?? 0;
        final bTime = b.createdAt?.millisecondsSinceEpoch ?? 0;
        return bTime.compareTo(aTime);
      });
      return records;
    });
  }

  Future<void> addExpense(ExpenseRecordModel record) async {
    await _collection.add(record.toMap());
  }

  Future<void> deleteExpense(String recordId) async {
    await _collection.doc(recordId).delete();
  }
}
