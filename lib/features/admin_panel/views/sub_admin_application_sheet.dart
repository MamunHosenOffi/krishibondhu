import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../authentication/models/user_model.dart';

typedef DocMap = Map<String, dynamic>;
typedef DocQuery = QuerySnapshot<DocMap>;

class _InboxFeedItem {
  final String title;
  final String body;
  final String meta;
  final IconData icon;
  final Color color;
  final AlertRouteTarget target;
  final bool isRecruitment;
  final DateTime createdAt;

  const _InboxFeedItem({
    required this.title,
    required this.body,
    required this.meta,
    required this.icon,
    required this.color,
    required this.target,
    required this.createdAt,
    this.isRecruitment = false,
  });
}

DateTime _parseAnyDate(dynamic raw) {
  if (raw is Timestamp) return raw.toDate();
  if (raw is String) {
    return DateTime.tryParse(raw.trim()) ??
        DateTime.fromMillisecondsSinceEpoch(0);
  }
  return DateTime.fromMillisecondsSinceEpoch(0);
}

class SubAdminNewsInboxSheet extends StatelessWidget {
  final bool isBangla;
  final UserModel user;
  final ValueChanged<AlertRouteTarget>? onSelectTarget;

  const SubAdminNewsInboxSheet({
    super.key,
    required this.isBangla,
    required this.user,
    this.onSelectTarget,
  });

  static Future<void> show(
    BuildContext context, {
    required bool isBangla,
    required UserModel user,
    ValueChanged<AlertRouteTarget>? onSelectTarget,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SubAdminNewsInboxSheet(
        isBangla: isBangla,
        user: user,
        onSelectTarget: onSelectTarget,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final db = FirebaseFirestore.instance;
    final userZilla = user.zilla.trim().toLowerCase();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.notifications_active_rounded,
                  color: AppColors.primaryGreen,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isBangla ? 'সকল আপডেট ও সতর্কতা' : 'Updates & Alerts',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryGreen,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 460),
              child: StreamBuilder<DocQuery>(
                stream: db
                    .collection('sub_admin_recruitment_news')
                    .limit(30)
                    .snapshots(),
                builder: (context, recruitSnap) {
                  return StreamBuilder<DocQuery>(
                    stream: db
                        .collection('disaster_alerts')
                        .limit(30)
                        .snapshots(),
                    builder: (context, disasterSnap) {
                      return StreamBuilder<DocQuery>(
                        stream: db
                            .collection('agriculture_tips')
                            .limit(30)
                            .snapshots(),
                        builder: (context, tipsSnap) {
                          if (recruitSnap.connectionState ==
                                  ConnectionState.waiting &&
                              disasterSnap.connectionState ==
                                  ConnectionState.waiting &&
                              tipsSnap.connectionState ==
                                  ConnectionState.waiting) {
                            return const Center(
                              child: Padding(
                                padding: EdgeInsets.all(24),
                                child: CircularProgressIndicator(),
                              ),
                            );
                          }

                          final items = <_InboxFeedItem>[];

                          for (final doc in recruitSnap.data?.docs ?? []) {
                            final d = doc.data();
                            final targetZilla = (d['targetZilla'] ?? 'All')
                                .toString()
                                .trim();
                            final matchesArea =
                                targetZilla.toLowerCase() == 'all' ||
                                targetZilla.toLowerCase() == userZilla;
                            if (!matchesArea) continue;

                            items.add(
                              _InboxFeedItem(
                                title:
                                    (d['title'] ??
                                            (isBangla
                                                ? 'সাব-অ্যাডমিন নিয়োগ'
                                                : 'Sub-Admin Recruitment'))
                                        .toString(),
                                body: (d['message'] ?? '').toString(),
                                meta: isBangla
                                    ? 'এলাকা: $targetZilla • ট্যাপ করে আবেদন করুন'
                                    : 'Area: $targetZilla • Tap to apply',
                                icon: Icons.campaign_rounded,
                                color: const Color(0xFF0D9488),
                                target: AlertRouteTarget.home,
                                isRecruitment: true,
                                createdAt: _parseAnyDate(
                                  d['createdAt'] ?? d['createdAtIso'],
                                ),
                              ),
                            );
                          }

                          for (final doc in disasterSnap.data?.docs ?? []) {
                            final d = doc.data();
                            items.add(
                              _InboxFeedItem(
                                title:
                                    (d['title'] ??
                                            (isBangla
                                                ? 'দুর্যোগ সতর্কতা'
                                                : 'Disaster Alert'))
                                        .toString(),
                                body: (d['details'] ?? d['description'] ?? '')
                                    .toString(),
                                meta: (d['subtitle'] ?? d['zilla'] ?? '')
                                    .toString(),
                                icon: Icons.warning_amber_rounded,
                                color: const Color(0xFFDC2626),
                                target: AlertRouteTarget.disaster,
                                createdAt: _parseAnyDate(d['createdAt']),
                              ),
                            );
                          }

                          for (final doc in tipsSnap.data?.docs ?? []) {
                            final d = doc.data();
                            items.add(
                              _InboxFeedItem(
                                title:
                                    (d['title'] ??
                                            (isBangla
                                                ? 'কৃষি পরামর্শ'
                                                : 'Agri Tip'))
                                        .toString(),
                                body: (d['details'] ?? d['description'] ?? '')
                                    .toString(),
                                meta: (d['subtitle'] ?? '').toString(),
                                icon: Icons.menu_book_rounded,
                                color: const Color(0xFF4F46E5),
                                target: AlertRouteTarget.tips,
                                createdAt: _parseAnyDate(d['createdAt']),
                              ),
                            );
                          }

                          items.sort(
                            (a, b) => b.createdAt.compareTo(a.createdAt),
                          );

                          if (items.isEmpty) {
                            return Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Text(
                                  isBangla
                                      ? 'বর্তমানে কোনো নতুন আপডেট নেই।'
                                      : 'No updates right now.',
                                ),
                              ),
                            );
                          }

                          return ListView.separated(
                            shrinkWrap: true,
                            itemCount: items.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, i) {
                              final item = items[i];
                              return InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () {
                                  Navigator.pop(context);
                                  if (item.isRecruitment &&
                                      !user.isAdmin &&
                                      !user.isSuperAdmin) {
                                    SubAdminApplySheet.show(
                                      context,
                                      isBangla: isBangla,
                                      user: user,
                                    );
                                  } else {
                                    onSelectTarget?.call(item.target);
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF6F9F7),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: item.color.withValues(alpha: 0.35),
                                    ),
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Icon(
                                        item.icon,
                                        color: item.color,
                                        size: 22,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item.title,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14.5,
                                              ),
                                            ),
                                            if (item.body.isNotEmpty) ...[
                                              const SizedBox(height: 4),
                                              Text(
                                                item.body,
                                                maxLines: 4,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ],
                                            if (item.meta.isNotEmpty) ...[
                                              const SizedBox(height: 4),
                                              Text(
                                                item.meta,
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w600,
                                                  color: item.color,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      const Icon(
                                        Icons.chevron_right_rounded,
                                        color: Colors.black45,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SubAdminApplySheet extends StatefulWidget {
  final bool isBangla;
  final UserModel user;

  const SubAdminApplySheet({
    super.key,
    required this.isBangla,
    required this.user,
  });

  static Future<void> show(
    BuildContext context, {
    required bool isBangla,
    required UserModel user,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SubAdminApplySheet(isBangla: isBangla, user: user),
    );
  }

  @override
  State<SubAdminApplySheet> createState() => _SubAdminApplySheetState();
}

class _SubAdminApplySheetState extends State<SubAdminApplySheet> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  late final TextEditingController _nameCtrl = TextEditingController(
    text: widget.user.name,
  );
  late final TextEditingController _phoneCtrl = TextEditingController(
    text: widget.user.phone,
  );
  late final TextEditingController _emailCtrl = TextEditingController(
    text: widget.user.email,
  );
  final _ageCtrl = TextEditingController();
  final _educationCtrl = TextEditingController();
  final _skillsCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();

  Uint8List? _photoBytes;
  bool _submitting = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _ageCtrl.dispose();
    _educationCtrl.dispose();
    _skillsCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 65,
      maxWidth: 720,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    setState(() => _photoBytes = bytes);
  }

  Future<void> _submit() async {
    final isBn = widget.isBangla;
    if (_submitting) return;
    if (!_formKey.currentState!.validate()) return;

    if (_photoBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isBn
                ? 'আবেদন জমা দিতে অবশ্যই আপনার ছবি যুক্ত করুন।'
                : 'Your photo is required to submit the application.',
          ),
          backgroundColor: Colors.red.shade700,
        ),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      await FirebaseFirestore.instance
          .collection('admin_applications')
          .doc(widget.user.uid)
          .set({
            'uid': widget.user.uid,
            'name': _nameCtrl.text.trim(),
            'age': _ageCtrl.text.trim(),
            'phone': _phoneCtrl.text.trim(),
            'email': _emailCtrl.text.trim().toLowerCase(),
            'education': _educationCtrl.text.trim(),
            'experience': _skillsCtrl.text.trim(),
            'address': _addressCtrl.text.trim(),
            'zilla': widget.user.zilla,
            'upazila': widget.user.upazila,
            'photoBase64': base64Encode(_photoBytes!),
            'interviewMode': 'Google Meet',
            'status': 'pending',
            'appliedAt': DateTime.now().toIso8601String(),
          });

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isBn
                ? 'আবেদন সফলভাবে জমা হয়েছে! Google Meet ইন্টারভিউয়ের জন্য আপডেট দেখুন।'
                : 'Application submitted! Watch notifications for Google Meet interview.',
          ),
          backgroundColor: AppColors.primaryGreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isBn = widget.isBangla;
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.badge_outlined,
                    color: AppColors.primaryGreen,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isBn
                          ? 'সাব-অ্যাডমিনের জন্য আবেদন'
                          : 'Apply for Sub-Admin',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryGreen,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Center(
                child: InkWell(
                  onTap: _pickPhoto,
                  child: CircleAvatar(
                    radius: 42,
                    backgroundColor: Colors.green.shade100,
                    backgroundImage: _photoBytes != null
                        ? MemoryImage(_photoBytes!)
                        : null,
                    child: _photoBytes == null
                        ? const Icon(Icons.add_a_photo, size: 30)
                        : null,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Center(
                child: Text(
                  isBn ? 'ছবি আবশ্যক *' : 'Photo Required *',
                  style: TextStyle(
                    fontSize: 12,
                    color: _photoBytes == null ? Colors.red : Colors.green,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameCtrl,
                decoration: InputDecoration(
                  labelText: isBn ? 'পূর্ণ নাম *' : 'Full Name *',
                  border: const OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _ageCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: isBn ? 'বয়স *' : 'Age *',
                  border: const OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: isBn ? 'মোবাইল নম্বর *' : 'Phone Number *',
                  border: const OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().length < 11) ? 'Invalid' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: isBn
                      ? 'ইমেইল (Google Meet ইন্টারভিউয়ের জন্য) *'
                      : 'Email (for Google Meet) *',
                  border: const OutlineInputBorder(),
                ),
                validator: (v) => (v == null || !v.contains('@'))
                    ? 'Valid email required'
                    : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _educationCtrl,
                decoration: InputDecoration(
                  labelText: isBn
                      ? 'শিক্ষাগত যোগ্যতা *'
                      : 'Educational Qualification *',
                  border: const OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _skillsCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: isBn
                      ? 'আপনি কী কী জানেন / দক্ষতা ও অভিজ্ঞতা *'
                      : 'Skills & Experience *',
                  border: const OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _addressCtrl,
                decoration: InputDecoration(
                  labelText: isBn ? 'বর্তমান ঠিকানা *' : 'Current Address *',
                  border: const OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: _submitting ? null : _submit,
                child: _submitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(isBn ? 'আবেদন জমা দিন' : 'Submit Application'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
