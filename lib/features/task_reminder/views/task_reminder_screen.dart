import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../authentication/models/user_model.dart';
import '../data/task_reminder_repository.dart';
import '../models/task_reminder_model.dart';

class TaskReminderScreen extends StatefulWidget {
  final ValueNotifier<bool> isBanglaNotifier;
  final UserModel user;
  final TaskReminderRepository? repository;

  const TaskReminderScreen({
    super.key,
    required this.isBanglaNotifier,
    required this.user,
    this.repository,
  });

  @override
  State<TaskReminderScreen> createState() => _TaskReminderScreenState();
}

class _TaskReminderScreenState extends State<TaskReminderScreen> {
  late final TaskReminderRepository _repo;

  static const List<String> _categories = [
    'Irrigation',
    'Fertilizer',
    'Pesticide',
    'Harvest',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? TaskReminderRepository();
  }

  String _categoryLabel(String cat, bool isBn) {
    if (!isBn) return cat;
    switch (cat) {
      case 'Irrigation':
        return 'সেচ';
      case 'Fertilizer':
        return 'সার প্রয়োগ';
      case 'Pesticide':
        return 'কীটনাশক';
      case 'Harvest':
        return 'ফসল কাটা';
      default:
        return 'অন্যান্য';
    }
  }

  IconData _categoryIcon(String cat) {
    switch (cat) {
      case 'Irrigation':
        return Icons.water_drop_outlined;
      case 'Fertilizer':
        return Icons.science_outlined;
      case 'Pesticide':
        return Icons.bug_report_outlined;
      case 'Harvest':
        return Icons.agriculture_outlined;
      default:
        return Icons.task_alt_outlined;
    }
  }

  Color _categoryColor(String cat) {
    switch (cat) {
      case 'Irrigation':
        return const Color(0xFF0D9488);
      case 'Fertilizer':
        return const Color(0xFF15803D);
      case 'Pesticide':
        return const Color(0xFFD97706);
      case 'Harvest':
        return const Color(0xFF7C3AED);
      default:
        return const Color(0xFF475569);
    }
  }

  String _formatDate(DateTime dt) {
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
  }

  void _showAddReminderSheet(bool isBn) {
    final titleCtrl = TextEditingController();
    final cropCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    String selectedCat = 'Irrigation';
    DateTime selectedDate = DateTime.now().add(const Duration(days: 1));
    bool isSaving = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          return Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              MediaQuery.of(ctx).viewInsets.bottom + 16,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    isBn ? 'নতুন কাজের রিমাইন্ডার' : 'New Task Reminder',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryGreen,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: titleCtrl,
                    decoration: InputDecoration(
                      labelText: isBn ? 'কাজের শিরোনাম' : 'Task Title',
                      hintText: isBn
                          ? 'যেমন: বোরো ধানে ইউরিয়া সার দেওয়া'
                          : 'e.g., Apply Urea to Boro Rice',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: cropCtrl,
                          decoration: InputDecoration(
                            labelText: isBn ? 'ফসলের নাম' : 'Crop Name',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: selectedCat,
                          decoration: InputDecoration(
                            labelText: isBn ? 'ধরন' : 'Category',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          items: _categories
                              .map(
                                (c) => DropdownMenuItem<String>(
                                  value: c,
                                  child: Text(_categoryLabel(c, isBn)),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setLocal(() => selectedCat = val);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: selectedDate,
                        firstDate: DateTime.now().subtract(
                          const Duration(days: 1),
                        ),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (picked != null) {
                        setLocal(() => selectedDate = picked);
                      }
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: isBn ? 'নির্ধারিত তারিখ' : 'Due Date',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        suffixIcon: const Icon(Icons.calendar_today, size: 18),
                      ),
                      child: Text(_formatDate(selectedDate)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: notesCtrl,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: isBn ? 'নোট (ঐচ্ছিক)' : 'Notes (optional)',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    onPressed: isSaving
                        ? null
                        : () async {
                            final title = titleCtrl.text.trim();
                            if (title.isEmpty) {
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    isBn
                                        ? 'অনুগ্রহ করে কাজের শিরোনাম লিখুন।'
                                        : 'Please enter a task title.',
                                  ),
                                ),
                              );
                              return;
                            }
                            setLocal(() => isSaving = true);
                            try {
                              await _repo.addReminder(
                                TaskReminderModel(
                                  id: '',
                                  userId: widget.user.uid,
                                  title: title,
                                  cropName: cropCtrl.text.trim(),
                                  category: selectedCat,
                                  dueDate: selectedDate,
                                  notes: notesCtrl.text.trim(),
                                  createdAt: DateTime.now(),
                                ),
                              );
                              if (ctx.mounted) Navigator.pop(ctx);
                            } catch (e) {
                              setLocal(() => isSaving = false);
                              if (ctx.mounted) {
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      isBn
                                          ? 'সংরক্ষণ করা যায়নি: $e'
                                          : 'Failed to save: $e',
                                    ),
                                  ),
                                );
                              }
                            }
                          },
                    icon: isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(
                      isBn ? 'রিমাইন্ডার সেভ করুন' : 'Save Reminder',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryGreen,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ).then((_) {
      titleCtrl.dispose();
      cropCtrl.dispose();
      notesCtrl.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: widget.isBanglaNotifier,
      builder: (context, isBn, _) {
        return Scaffold(
          backgroundColor: const Color(0xFFF6F9F7),
          appBar: AppBar(
            backgroundColor: AppColors.primaryGreen,
            foregroundColor: Colors.white,
            title: Text(
              isBn ? 'কাজের রিমাইন্ডার' : 'Farming Task Reminders',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showAddReminderSheet(isBn),
            backgroundColor: AppColors.primaryGreen,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add_task),
            label: Text(isBn ? 'নতুন কাজ' : 'Add Task'),
          ),
          body: StreamBuilder<List<TaskReminderModel>>(
            stream: _repo.watchUserReminders(widget.user.uid),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Text(
                    isBn
                        ? 'রিমাইন্ডার লোড করা যায়নি।'
                        : 'Failed to load reminders.',
                    style: TextStyle(color: Colors.red.shade700),
                  ),
                );
              }
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final items = snapshot.data ?? [];
              if (items.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.event_note_outlined,
                        size: 56,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        isBn
                            ? 'এখনো কোনো কাজের রিমাইন্ডার নেই।'
                            : 'No farming task reminders yet.',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 84),
                itemCount: items.length,
                itemBuilder: (context, i) {
                  final item = items[i];
                  final color = _categoryColor(item.category);
                  final isOverdue =
                      !item.isCompleted &&
                      item.dueDate.isBefore(
                        DateTime(
                          DateTime.now().year,
                          DateTime.now().month,
                          DateTime.now().day,
                        ),
                      );

                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: item.isCompleted
                          ? Colors.grey.shade100
                          : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isOverdue
                            ? Colors.red.shade300
                            : Colors.grey.shade200,
                      ),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      leading: Checkbox(
                        value: item.isCompleted,
                        activeColor: AppColors.primaryGreen,
                        onChanged: (val) {
                          if (val != null) {
                            _repo.toggleCompleted(item.id, val);
                          }
                        },
                      ),
                      title: Text(
                        item.title,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14.5,
                          decoration: item.isCompleted
                              ? TextDecoration.lineThrough
                              : null,
                          color: item.isCompleted
                              ? Colors.grey.shade600
                              : const Color(0xFF0F172A),
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: color.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      _categoryIcon(item.category),
                                      size: 13,
                                      color: color,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      _categoryLabel(item.category, isBn),
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: color,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (item.cropName.isNotEmpty)
                                Text(
                                  '• ${item.cropName}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade700,
                                  ),
                                ),
                              Text(
                                '• ${_formatDate(item.dueDate)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isOverdue
                                      ? Colors.red.shade700
                                      : Colors.grey.shade700,
                                  fontWeight: isOverdue
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              ),
                            ],
                          ),
                          if (item.notes.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              item.notes,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ],
                      ),
                      trailing: IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.redAccent,
                        ),
                        onPressed: () => _repo.deleteReminder(item.id),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        );
      },
    );
  }
}
