import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/task_reminder_model.dart';

class TaskReminderRepository {
  TaskReminderRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference get _collection =>
      _firestore.collection('farmer_reminders');

  Stream<List<TaskReminderModel>> watchUserReminders(String userId) {
    return _collection.where('userId', isEqualTo: userId).snapshots().map((
      snapshot,
    ) {
      final items = snapshot.docs
          .map((doc) => TaskReminderModel.fromDoc(doc))
          .toList();

      // Incomplete tasks first, then sort by earliest due date
      items.sort((a, b) {
        if (a.isCompleted != b.isCompleted) {
          return a.isCompleted ? 1 : -1;
        }
        return a.dueDate.compareTo(b.dueDate);
      });
      return items;
    });
  }

  Future<void> addReminder(TaskReminderModel reminder) async {
    await _collection.add(reminder.toMap());
  }

  Future<void> toggleCompleted(String id, bool isCompleted) async {
    await _collection.doc(id).update({'isCompleted': isCompleted});
  }

  Future<void> deleteReminder(String id) async {
    await _collection.doc(id).delete();
  }
}
