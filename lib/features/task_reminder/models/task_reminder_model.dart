import 'package:cloud_firestore/cloud_firestore.dart';

class TaskReminderModel {
  final String id;
  final String userId;
  final String title;
  final String cropName;
  final String category; // Irrigation, Fertilizer, Pesticide, Harvest, Other
  final DateTime dueDate;
  final String notes;
  final bool isCompleted;
  final DateTime? createdAt;

  const TaskReminderModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.cropName,
    required this.category,
    required this.dueDate,
    this.notes = '',
    this.isCompleted = false,
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'title': title,
      'cropName': cropName,
      'category': category,
      'dueDate': Timestamp.fromDate(dueDate),
      'notes': notes,
      'isCompleted': isCompleted,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
    };
  }

  factory TaskReminderModel.fromDoc(DocumentSnapshot doc) {
    final raw = doc.data();
    final d = raw is Map<String, dynamic> ? raw : <String, dynamic>{};

    DateTime parseDate(dynamic val, DateTime fallback) {
      if (val is Timestamp) return val.toDate();
      if (val != null) {
        return DateTime.tryParse(val.toString()) ?? fallback;
      }
      return fallback;
    }

    return TaskReminderModel(
      id: doc.id,
      userId: (d['userId'] ?? '').toString(),
      title: (d['title'] ?? '').toString(),
      cropName: (d['cropName'] ?? '').toString(),
      category: (d['category'] ?? 'Other').toString(),
      dueDate: parseDate(d['dueDate'], DateTime.now()),
      notes: (d['notes'] ?? '').toString(),
      isCompleted: d['isCompleted'] == true,
      createdAt: d['createdAt'] != null
          ? parseDate(d['createdAt'], DateTime.now())
          : null,
    );
  }
}
