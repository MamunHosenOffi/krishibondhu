import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../../core/services/krishi_ai_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../authentication/models/user_model.dart';

typedef FirestoreMap = Map<String, dynamic>;

class CropManagementScreen extends StatefulWidget {
  final ValueNotifier<bool> isBanglaNotifier;
  final UserModel user;

  const CropManagementScreen({
    super.key,
    required this.isBanglaNotifier,
    required this.user,
  });

  @override
  State<CropManagementScreen> createState() => _CropManagementScreenState();
}

class _CropManagementScreenState extends State<CropManagementScreen> {
  static const List<String> _stagesBn = [
    'বীজ বপন',
    'চারা গজানো',
    'বাড়ন্ত / পরিচর্যা',
    'কাটার উপযোগী',
  ];

  static const List<String> _stagesEn = [
    'Sown',
    'Germinating',
    'Growing / Care',
    'Ready to Harvest',
  ];

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  late final CollectionReference<FirestoreMap> _catalogRef;
  late final CollectionReference<FirestoreMap> _cropsRef;
  late final Stream<QuerySnapshot<FirestoreMap>> _catalogStream;
  late final Stream<QuerySnapshot<FirestoreMap>> _cropsStream;
  late final String _queryUid;
  String? _cachedIp;

  @override
  void initState() {
    super.initState();
    final authUid = FirebaseAuth.instance.currentUser?.uid;
    _queryUid = (authUid != null && authUid.isNotEmpty)
        ? authUid
        : widget.user.uid;

    _catalogRef = _firestore
        .collection('crops_catalog')
        .withConverter<FirestoreMap>(
          fromFirestore: (snap, _) =>
              Map<String, dynamic>.from(snap.data() ?? <String, dynamic>{}),
          toFirestore: (data, _) => data,
        );

    _cropsRef = _firestore
        .collection('farmer_crops')
        .withConverter<FirestoreMap>(
          fromFirestore: (snap, _) =>
              Map<String, dynamic>.from(snap.data() ?? <String, dynamic>{}),
          toFirestore: (data, _) => data,
        );

    _catalogStream = _catalogRef.snapshots();
    _cropsStream = _cropsRef.where('userId', isEqualTo: _queryUid).snapshots();
  }

  String _sortableDate(dynamic raw) {
    if (raw == null) return '';
    if (raw is Timestamp) return raw.toDate().toIso8601String();
    return raw.toString();
  }

  Future<String> _getClientIp() async {
    if (_cachedIp != null && _cachedIp!.isNotEmpty) return _cachedIp!;
    try {
      final res = await http
          .get(Uri.parse('https://api.ipify.org?format=json'))
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map && decoded['ip'] != null) {
          _cachedIp = decoded['ip'].toString();
          return _cachedIp!;
        }
      }
    } catch (_) {}
    return 'unknown';
  }

  Future<void> _logUserActivity({
    required String actionType,
    required String summary,
    String? docId,
  }) async {
    if (_queryUid.isEmpty) return;

    try {
      final ip = await _getClientIp();
      final payload = <String, dynamic>{
        'actorUid': _queryUid,
        'actorName': widget.user.name,
        'actorRole': widget.user.isSuperAdmin
            ? 'SuperAdmin'
            : (widget.user.isAdmin ? 'SubAdmin' : 'Farmer'),
        'category': 'USER_ACTIVITY',
        'actionType': actionType,
        'summary': summary,
        'ipAddress': ip,
        'timestamp': DateTime.now().toIso8601String(),
      };

      final logsRef = _firestore.collection('user_activity_logs');
      if (docId != null && docId.isNotEmpty) {
        await logsRef.doc(docId).set(payload, SetOptions(merge: true));
      } else {
        await logsRef.add(payload);
      }

      await _firestore.collection('users').doc(_queryUid).set({
        'lastIp': ip,
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  Future<void> _logCropAudit(String action, String details) async {
    if (!widget.user.isAdmin || _queryUid.isEmpty) return;
    try {
      await _firestore.collection('admin_audit_logs').add({
        'actorUid': _queryUid,
        'actorName': widget.user.name,
        'actorRole': widget.user.isSuperAdmin ? 'SuperAdmin' : 'SubAdmin',
        'action': action,
        'details':
            '${widget.user.name} (${widget.user.isSuperAdmin ? "SuperAdmin" : "SubAdmin"}) -> $details',
        'timestamp': DateTime.now().toIso8601String(),
      });
    } catch (_) {}
  }

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  String _formatDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  double _calculateProgress(String sowingStr, String harvestStr) {
    final sRaw = DateTime.tryParse(sowingStr);
    final hRaw = DateTime.tryParse(harvestStr);
    if (sRaw == null || hRaw == null) return 0.0;
    final s = _dateOnly(sRaw);
    final h = _dateOnly(hRaw);
    if (!h.isAfter(s)) return 0.0;
    final today = _dateOnly(DateTime.now());
    final totalDays = h.difference(s).inDays;
    final passedDays = today.difference(s).inDays;
    return (passedDays / totalDays).clamp(0.0, 1.0);
  }

  int _daysPassed(String sowingStr) {
    final sRaw = DateTime.tryParse(sowingStr);
    if (sRaw == null) return 0;
    final diff = _dateOnly(DateTime.now()).difference(_dateOnly(sRaw)).inDays;
    return diff < 0 ? 0 : diff;
  }

  int _daysRemaining(String harvestStr) {
    final hRaw = DateTime.tryParse(harvestStr);
    if (hRaw == null) return 0;
    return _dateOnly(hRaw).difference(_dateOnly(DateTime.now())).inDays;
  }

  String _suggestedStage(double progress, bool isBn) {
    final stages = isBn ? _stagesBn : _stagesEn;
    if (progress < 0.20) return stages[0];
    if (progress < 0.45) return stages[1];
    if (progress < 0.90) return stages[2];
    return stages[3];
  }

  String _normalize(String text) {
    return text.toLowerCase().replaceAll(RegExp(r'[\s\-_/]+'), '');
  }

  FirestoreMap? _findMatchingCatalog(
    String cropName,
    List<FirestoreMap> catalogItems,
  ) {
    final target = _normalize(cropName);
    if (target.isEmpty) return null;
    for (final item in catalogItems) {
      final title = _normalize((item['title'] ?? '').toString());
      if (title.isNotEmpty &&
          (title == target ||
              title.contains(target) ||
              target.contains(title))) {
        return item;
      }
    }
    return null;
  }

  Future<void> _showAddCropSheet(
    bool isBn,
    List<FirestoreMap> catalogItems,
  ) async {
    final formKey = GlobalKey<FormState>();
    final cropController = TextEditingController();
    final plotController = TextEditingController();
    final landController = TextEditingController();
    String selectedSeason = isBn ? 'রবি মৌসুম' : 'Rabi Season';
    DateTime sowingDate = _dateOnly(DateTime.now());
    DateTime harvestDate = sowingDate.add(const Duration(days: 90));
    bool isSaving = false;

    final seasons = isBn
        ? ['রবি মৌসুম', 'খরিফ-১ (গ্রীষ্ম)', 'খরিফ-২ (বর্ষা)', 'সারা বছর']
        : [
            'Rabi Season',
            'Kharif-1 (Summer)',
            'Kharif-2 (Monsoon)',
            'Year-round',
          ];

    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (sheetContext) => StatefulBuilder(
          builder: (builderContext, setSheetState) {
            Future<void> pickDate(bool isSowing) async {
              final initial = isSowing ? sowingDate : harvestDate;
              final picked = await showDatePicker(
                context: builderContext,
                initialDate: initial,
                firstDate: DateTime(2024),
                lastDate: DateTime(2030),
              );
              if (picked != null) {
                setSheetState(() {
                  if (isSowing) {
                    sowingDate = _dateOnly(picked);
                    if (harvestDate.isBefore(sowingDate)) {
                      harvestDate = sowingDate.add(const Duration(days: 90));
                    }
                  } else {
                    harvestDate = _dateOnly(picked);
                  }
                });
              }
            }

            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(builderContext).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        isBn ? 'নতুন ফসল যুক্ত করুন' : 'Add New Crop Record',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.cropPrimary,
                        ),
                      ),
                      if (catalogItems.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          isBn
                              ? 'অ্যাডমিন অনুমোদিত ফসল (ট্যাপ করে সিলেক্ট করুন):'
                              : 'Admin Catalog Crops (tap to select):',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade700,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: catalogItems.take(8).map((item) {
                            final title = (item['title'] ?? '').toString();
                            return ActionChip(
                              label: Text(
                                title,
                                style: const TextStyle(fontSize: 11.5),
                              ),
                              backgroundColor: AppColors.cropBg,
                              onPressed: () => setSheetState(
                                () => cropController.text = title,
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: cropController,
                        decoration: InputDecoration(
                          labelText: isBn
                              ? 'ফসলের নাম (যেমন: ব্রি ধান-২৮, আলু, টমেটো)'
                              : 'Crop Name (e.g. BRRI Dhan-28, Potato)',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        validator: (v) =>
                            v == null || v.trim().isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: plotController,
                        decoration: InputDecoration(
                          labelText: isBn
                              ? 'জমির নাম / প্লট (যেমন: উত্তর পাড়ের জমি)'
                              : 'Plot / Field Name (e.g. North Field)',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        validator: (v) =>
                            v == null || v.trim().isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: selectedSeason,
                        decoration: InputDecoration(
                          labelText: isBn ? 'চাষের মৌসুম' : 'Farming Season',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        items: seasons
                            .map(
                              (s) => DropdownMenuItem(value: s, child: Text(s)),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setSheetState(() => selectedSeason = val);
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: landController,
                        decoration: InputDecoration(
                          labelText: isBn
                              ? 'জমির পরিমাণ (যেমন: ৫০ শতাংশ / ১ বিঘা)'
                              : 'Land Area (e.g. 50 Decimal / 1 Bigha)',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        validator: (v) =>
                            v == null || v.trim().isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => pickDate(true),
                              icon: const Icon(Icons.calendar_today, size: 16),
                              label: Text(
                                '${isBn ? "বপন" : "Sowing"}: ${_formatDate(sowingDate)}',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => pickDate(false),
                              icon: const Icon(Icons.agriculture, size: 16),
                              label: Text(
                                '${isBn ? "কাটা" : "Harvest"}: ${_formatDate(harvestDate)}',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 48,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.cropPrimary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.check_circle_outline),
                          onPressed: isSaving
                              ? null
                              : () async {
                                  if (!formKey.currentState!.validate()) return;
                                  setSheetState(() => isSaving = true);

                                  final nav = Navigator.of(sheetContext);
                                  final messenger = ScaffoldMessenger.of(
                                    builderContext,
                                  );

                                  try {
                                    final cropName = cropController.text.trim();
                                    final plotName = plotController.text.trim();
                                    final landSize = landController.text.trim();
                                    final initialStage = isBn
                                        ? _stagesBn.first
                                        : _stagesEn.first;

                                    await _cropsRef.add({
                                      'userId': _queryUid,
                                      'farmerName': widget.user.name,
                                      'zilla': widget.user.zilla,
                                      'upazila': widget.user.upazila,
                                      'cropName': cropName,
                                      'plotName': plotName,
                                      'season': selectedSeason,
                                      'landSize': landSize,
                                      'sowingDate': _formatDate(sowingDate),
                                      'harvestDate': _formatDate(harvestDate),
                                      'stage': initialStage,
                                      'completedSteps': <String>[],
                                      'createdAt': DateTime.now()
                                          .toIso8601String(),
                                    });

                                    await _logUserActivity(
                                      actionType: 'USER_ADDED_CROP',
                                      summary:
                                          '${widget.user.name} নতুন ফসল যোগ করেছেন: "$cropName" ($plotName - $landSize)',
                                    );

                                    await _logCropAudit(
                                      'ADD_CROP_RECORD',
                                      'Added crop "$cropName" ($plotName - $landSize)',
                                    );

                                    nav.pop();
                                    messenger.showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          isBn
                                              ? 'ফসলের তথ্য সংরক্ষণ করা হয়েছে!'
                                              : 'Crop record saved!',
                                        ),
                                        backgroundColor: Colors.green.shade700,
                                      ),
                                    );
                                  } catch (e) {
                                    if (builderContext.mounted) {
                                      setSheetState(() => isSaving = false);
                                    }
                                    messenger.showSnackBar(
                                      SnackBar(
                                        content: Text(e.toString()),
                                        backgroundColor: Colors.red.shade700,
                                      ),
                                    );
                                  }
                                },
                          label: isSaving
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  isBn ? 'সংরক্ষণ করুন' : 'Save Crop',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      );
    } finally {
      cropController.dispose();
      plotController.dispose();
      landController.dispose();
    }
  }

  Future<void> _showAiAssistantDialog(FirestoreMap cropData, bool isBn) async {
    final questionController = TextEditingController();
    String aiReply = '';
    bool isLoading = true;
    bool hasInitialized = false;

    Future<void> fetchAdvice(
      StateSetter setDialogState, {
      String? question,
    }) async {
      setDialogState(() => isLoading = true);

      final res = await KrishiAiService().getCropManagementAdvice(
        cropName: (cropData['cropName'] ?? '').toString(),
        season: (cropData['season'] ?? '').toString(),
        landSize: (cropData['landSize'] ?? '').toString(),
        zilla: widget.user.zilla,
        upazila: widget.user.upazila,
        isBangla: isBn,
        customQuestion: question,
      );

      if (!mounted) return;
      setDialogState(() {
        aiReply = res;
        isLoading = false;
      });
    }

    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) {
            if (!hasInitialized) {
              hasInitialized = true;
              Future.microtask(() => fetchAdvice(setDialogState));
            }

            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Row(
                children: [
                  const Icon(Icons.auto_awesome, color: AppColors.aiPrimary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isBn
                          ? 'AI কৃষি সহকারী (${cropData['cropName']})'
                          : 'AI Crop Assistant (${cropData['cropName']})',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      isBn
                          ? 'অ্যাডমিন অফলাইনে থাকলেও AI থেকে তাৎক্ষণিক পরামর্শ নিন:'
                          : 'Instant AI guidance even when admins are offline:',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.aiBg.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: isLoading
                          ? const Center(
                              child: Padding(
                                padding: EdgeInsets.all(12.0),
                                child: CircularProgressIndicator(),
                              ),
                            )
                          : SelectableText(
                              aiReply,
                              style: const TextStyle(
                                fontSize: 13,
                                height: 1.45,
                              ),
                            ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: questionController,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) {
                        if (!isLoading) {
                          fetchAdvice(
                            setDialogState,
                            question: questionController.text.trim(),
                          );
                        }
                      },
                      decoration: InputDecoration(
                        hintText: isBn
                            ? 'বিশেষ কোনো প্রশ্ন লিখুন...'
                            : 'Ask a specific question...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        isDense: true,
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.aiPrimary,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: isLoading
                      ? null
                      : () => fetchAdvice(
                          setDialogState,
                          question: questionController.text.trim(),
                        ),
                  icon: const Icon(Icons.send, size: 16),
                  label: Text(isBn ? 'জিজ্ঞাসা করুন' : 'Ask AI'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(isBn ? 'বন্ধ করুন' : 'Close'),
                ),
              ],
            );
          },
        ),
      );
    } finally {
      questionController.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: widget.isBanglaNotifier,
      builder: (context, isBn, _) {
        final stages = isBn ? _stagesBn : _stagesEn;

        return StreamBuilder<QuerySnapshot<FirestoreMap>>(
          stream: _catalogStream,
          builder: (context, catalogSnapshot) {
            final catalogDocs = List.of(catalogSnapshot.data?.docs ?? [])
              ..sort(
                (a, b) => _sortableDate(
                  b.data()['createdAt'],
                ).compareTo(_sortableDate(a.data()['createdAt'])),
              );
            final List<FirestoreMap> catalogItems = catalogDocs
                .map((d) => Map<String, dynamic>.from(d.data()))
                .toList();

            return Scaffold(
              backgroundColor: AppColors.cardOffWhite,
              appBar: AppBar(
                backgroundColor: AppColors.cropPrimary,
                foregroundColor: Colors.white,
                title: Text(
                  isBn ? 'ফসল ব্যবস্থাপনা' : 'Crop Management',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              floatingActionButton: FloatingActionButton.extended(
                backgroundColor: AppColors.cropPrimary,
                foregroundColor: Colors.white,
                onPressed: () => _showAddCropSheet(isBn, catalogItems),
                icon: const Icon(Icons.add),
                label: Text(isBn ? 'ফসল যোগ করুন' : 'Add Crop'),
              ),
              body: StreamBuilder<QuerySnapshot<FirestoreMap>>(
                stream: _cropsStream,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final docs = List.of(snapshot.data?.docs ?? [])
                    ..sort(
                      (a, b) => _sortableDate(
                        b.data()['createdAt'],
                      ).compareTo(_sortableDate(a.data()['createdAt'])),
                    );

                  if (docs.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.grass,
                              size: 64,
                              color: AppColors.cropPrimary.withValues(
                                alpha: 0.6,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              isBn
                                  ? 'এখনো কোনো ফসলের তথ্য যুক্ত করা হয়নি। নিচের বাটন থেকে ফসল যোগ করুন।'
                                  : 'No crops tracked yet. Tap "Add Crop" below to start.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 15,
                                color: Colors.grey.shade700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 105),
                    itemCount: docs.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final doc = docs[index];
                      final data = Map<String, dynamic>.from(doc.data());
                      final String cropName = (data['cropName'] ?? '')
                          .toString();
                      final String plotName = (data['plotName'] ?? '')
                          .toString();
                      final String season = (data['season'] ?? '').toString();
                      final String landSize = (data['landSize'] ?? '')
                          .toString();
                      final String sowingDate = (data['sowingDate'] ?? '')
                          .toString();
                      final String harvestDate = (data['harvestDate'] ?? '')
                          .toString();
                      final List<String> completedSteps =
                          ((data['completedSteps'] as List?) ?? [])
                              .map((e) => e.toString())
                              .toList();

                      String currentStage = (data['stage'] ?? stages.first)
                          .toString();
                      if (!stages.contains(currentStage)) {
                        currentStage = stages.first;
                      }
                      final int stageIndex = stages.indexOf(currentStage);

                      final double progress = _calculateProgress(
                        sowingDate,
                        harvestDate,
                      );
                      final int passedDays = _daysPassed(sowingDate);
                      final int daysLeft = _daysRemaining(harvestDate);
                      final int percent = (progress * 100).round();
                      final String autoSuggested = _suggestedStage(
                        progress,
                        isBn,
                      );

                      // ধাপ-ভিত্তিক (Stage-Specific) করণীয় তালিকা
                      final checklist = KrishiAiService()
                          .getStageSpecificChecklist(
                            cropName: cropName,
                            stage: currentStage,
                            season: season,
                            sowingDate: sowingDate,
                            harvestDate: harvestDate,
                            isBangla: isBn,
                          );

                      final int stageDoneCount = checklist
                          .asMap()
                          .keys
                          .where(
                            (i) => completedSteps.contains(
                              'stage_${stageIndex}_step_$i',
                            ),
                          )
                          .length;

                      final matchedCatalog = _findMatchingCatalog(
                        cropName,
                        catalogItems,
                      );

                      return Card(
                        elevation: 2.5,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const CircleAvatar(
                                    backgroundColor: AppColors.cropBg,
                                    child: Icon(
                                      Icons.grass,
                                      color: AppColors.cropPrimary,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          cropName,
                                          style: const TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.cropPrimary,
                                          ),
                                        ),
                                        Text(
                                          '${plotName.isNotEmpty ? '$plotName • ' : ''}$season • ${isBn ? 'জমি' : 'Land'}: $landSize',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            color: Colors.grey.shade700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: Colors.red,
                                    ),
                                    onPressed: () async {
                                      await doc.reference.delete();
                                      await _logUserActivity(
                                        actionType: 'USER_DELETED_CROP',
                                        summary:
                                            '${widget.user.name} ফসল মুছে ফেলেছেন: "$cropName"',
                                      );
                                      await _logCropAudit(
                                        'DELETE_CROP_RECORD',
                                        'Deleted crop "$cropName"',
                                      );
                                    },
                                  ),
                                ],
                              ),
                              const Divider(height: 18),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.cropBg.withValues(
                                    alpha: 0.45,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          isBn
                                              ? 'ফসলের অগ্রগতি: $percent% ($passedDays দিন)'
                                              : 'Progress: $percent% ($passedDays days)',
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.cropPrimary,
                                          ),
                                        ),
                                        Text(
                                          daysLeft > 0
                                              ? (isBn
                                                    ? 'কাটার বাকি: $daysLeft দিন'
                                                    : '$daysLeft days left')
                                              : (isBn
                                                    ? 'কাটার সময় হয়েছে'
                                                    : 'Ready to harvest'),
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: daysLeft > 0
                                                ? Colors.orange.shade800
                                                : Colors.green.shade800,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: LinearProgressIndicator(
                                        value: progress,
                                        minHeight: 8,
                                        backgroundColor: Colors.grey.shade300,
                                        valueColor: AlwaysStoppedAnimation(
                                          daysLeft <= 0
                                              ? Colors.green.shade700
                                              : AppColors.cropPrimary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          '${isBn ? "বপন" : "Sowing"}: $sowingDate',
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                        Text(
                                          '${isBn ? "কাটা" : "Harvest"}: $harvestDate',
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      ],
                                    ),
                                    if (autoSuggested != currentStage) ...[
                                      const SizedBox(height: 6),
                                      Text(
                                        isBn
                                            ? 'সাজেস্টেড ধাপ: $autoSuggested'
                                            : 'Suggested stage: $autoSuggested',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.blueGrey.shade700,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              DropdownButtonFormField<String>(
                                initialValue: currentStage,
                                decoration: InputDecoration(
                                  labelText: isBn
                                      ? 'বর্তমান গ্রোথ ধাপ'
                                      : 'Current Growth Stage',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  isDense: true,
                                ),
                                items: stages
                                    .map(
                                      (st) => DropdownMenuItem(
                                        value: st,
                                        child: Text(st),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (val) async {
                                  if (val != null && val != currentStage) {
                                    await doc.reference.update({'stage': val});
                                    final stageKey = _normalize(val);
                                    await _logUserActivity(
                                      actionType: 'USER_UPDATED_CROP_STAGE',
                                      summary:
                                          '${widget.user.name} "$cropName" ফসলের ধাপ পরিবর্তন করেছেন: "$val"',
                                      docId: '${_queryUid}_${doc.id}_$stageKey',
                                    );
                                  }
                                },
                              ),
                              const SizedBox(height: 12),
                              Container(
                                decoration: BoxDecoration(
                                  color: AppColors.cropBg.withValues(
                                    alpha: 0.45,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: AppColors.cropPrimary.withValues(
                                      alpha: 0.25,
                                    ),
                                  ),
                                ),
                                child: ExpansionTile(
                                  key: ValueKey('stage_${doc.id}_$stageIndex'),
                                  tilePadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  childrenPadding: const EdgeInsets.fromLTRB(
                                    4,
                                    0,
                                    8,
                                    8,
                                  ),
                                  initiallyExpanded: true,
                                  leading: const Icon(
                                    Icons.checklist_rtl,
                                    color: AppColors.cropPrimary,
                                  ),
                                  title: Text(
                                    isBn
                                        ? '$currentStage ধাপের করণীয় ($stageDoneCount/${checklist.length})'
                                        : '$currentStage Action Plan ($stageDoneCount/${checklist.length})',
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.cropPrimary,
                                    ),
                                  ),
                                  children: checklist.asMap().entries.map((
                                    entry,
                                  ) {
                                    final int idx = entry.key;
                                    final item = entry.value;
                                    final String stepKey =
                                        'stage_${stageIndex}_step_$idx';
                                    final bool isDone = completedSteps.contains(
                                      stepKey,
                                    );

                                    return CheckboxListTile(
                                      dense: true,
                                      controlAffinity:
                                          ListTileControlAffinity.leading,
                                      activeColor: AppColors.cropPrimary,
                                      value: isDone,
                                      onChanged: (checked) async {
                                        final updated = List<String>.from(
                                          completedSteps,
                                        );
                                        if (checked == true) {
                                          if (!updated.contains(stepKey)) {
                                            updated.add(stepKey);
                                          }
                                        } else {
                                          updated.remove(stepKey);
                                        }
                                        await doc.reference.update({
                                          'completedSteps': updated,
                                        });
                                      },
                                      title: Text(
                                        item['step'] ?? '',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12.5,
                                          decoration: isDone
                                              ? TextDecoration.lineThrough
                                              : null,
                                          color: isDone
                                              ? Colors.grey.shade600
                                              : Colors.black87,
                                        ),
                                      ),
                                      subtitle: Text(
                                        item['detail'] ?? '',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: isDone
                                              ? Colors.grey.shade500
                                              : Colors.grey.shade800,
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                              if (matchedCatalog != null) ...[
                                const SizedBox(height: 10),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.amber.shade50,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: Colors.amber.shade300,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.admin_panel_settings,
                                            size: 18,
                                            color: Colors.amber.shade900,
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              isBn
                                                  ? 'অ্যাডমিন নির্দেশনা (${matchedCatalog['title'] ?? ''})'
                                                  : 'Admin Guide (${matchedCatalog['title'] ?? ''})',
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.amber.shade900,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      if ((matchedCatalog['subtitle'] ?? '')
                                          .toString()
                                          .isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          '${isBn ? "মৌসুম ও সার:" : "Season & Fertilizer:"} ${matchedCatalog['subtitle']}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                      if ((matchedCatalog['details'] ??
                                              matchedCatalog['description'] ??
                                              '')
                                          .toString()
                                          .isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          (matchedCatalog['details'] ??
                                                  matchedCatalog['description'])
                                              .toString(),
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey.shade800,
                                            height: 1.4,
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 4),
                                      Text(
                                        '${isBn ? "আপডেটকারী:" : "Updated by:"} ${matchedCatalog['updatedBy'] ?? 'Admin'}',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          color: Colors.grey.shade600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  onPressed: () =>
                                      _showAiAssistantDialog(data, isBn),
                                  icon: const Icon(
                                    Icons.auto_awesome,
                                    color: AppColors.aiPrimary,
                                    size: 18,
                                  ),
                                  label: Text(
                                    isBn
                                        ? 'AI সহকারী পরামর্শ (Admin Offline Helper)'
                                        : 'AI Assistant Advice (Admin Offline Helper)',
                                    style: const TextStyle(
                                      color: AppColors.aiPrimary,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(
                                      color: AppColors.aiPrimary,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                              ),
                            ],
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
      },
    );
  }
}
