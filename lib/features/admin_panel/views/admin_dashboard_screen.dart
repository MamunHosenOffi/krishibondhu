import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/constants/bd_locations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/components/app_drawer.dart';
import '../../authentication/data/auth_repository.dart';
import '../../authentication/models/user_model.dart';
import '../../market_price/views/market_price_screen.dart';
import 'super_admin_user_control_screen.dart';

typedef BoolNotifier = ValueNotifier<bool>;
typedef FirestoreMap = Map<String, dynamic>;
typedef QuerySnap = QuerySnapshot<FirestoreMap>;
typedef DocSnap = DocumentSnapshot<FirestoreMap>;
typedef AdminCardMap = Map<String, dynamic>;

class AdminDashboardScreen extends StatelessWidget {
  final BoolNotifier isBanglaNotifier;
  final UserModel user;

  static const Color _subAdminPrimary = Color(0xFF0F766E);
  static const Color subAdminAccent = Color(0xFF0D9488);

  const AdminDashboardScreen({
    super.key,
    required this.isBanglaNotifier,
    required this.user,
  });

  Future<void> _logAdminAction({
    required String action,
    required String details,
  }) async {
    try {
      await FirebaseFirestore.instance.collection('admin_audit_logs').add({
        'actorUid': user.uid,
        'actorName': user.name,
        'actorRole': user.isSuperAdmin ? 'SuperAdmin' : 'SubAdmin',
        'action': action,
        'details': details,
        'timestamp': DateTime.now().toIso8601String(),
      });
    } catch (_) {}
  }

  Future<bool> _confirmDelete(
    BuildContext context,
    bool isBn,
    String itemName,
  ) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text(isBn ? 'মুছে ফেলবেন?' : 'Confirm Delete'),
        content: Text(
          isBn
              ? 'আপনি কি "$itemName" স্থায়ীভাবে মুছে ফেলতে চান?'
              : 'Are you sure you want to permanently delete "$itemName"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(isBn ? 'বাতিল' : 'Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isBn ? 'হ্যাঁ, মুছুন' : 'Yes, Delete'),
          ),
        ],
      ),
    );
    return result == true;
  }

  // জরুরি দুর্যোগ সতর্কতা (ঝুঁকির মাত্রা, জেলা ও উপজেলা আলাদা ড্রপডাউনসহ)
  void _showDisasterAlertManagerSheet(BuildContext context, bool isBn) {
    final titleCtrl = TextEditingController();
    final instructionsCtrl = TextEditingController();

    final allZillas = <String>[
      isBn ? 'সকল জেলা' : 'All Districts',
      ...BdLocations.zillas,
    ];
    String selectedZilla = allZillas.contains(user.zilla)
        ? user.zilla
        : allZillas.first;

    List<String> buildUpazilaList(String zilla) {
      if (zilla == 'সকল জেলা' || zilla == 'All Districts') {
        return [isBn ? 'সকল উপজেলা' : 'All Upazilas'];
      }
      return [
        isBn ? 'সকল উপজেলা' : 'All Upazilas',
        ...BdLocations.getUpazilas(zilla),
      ];
    }

    List<String> upazilas = buildUpazilaList(selectedZilla);
    String selectedUpazila = upazilas.contains(user.upazila)
        ? user.upazila
        : upazilas.first;

    final severityOptions = [
      {'value': 'High', 'bn': 'উচ্চ ঝুঁকি (High)', 'en': 'High Risk'},
      {'value': 'Medium', 'bn': 'মাঝারি ঝুঁকি (Medium)', 'en': 'Medium Risk'},
      {'value': 'Low', 'bn': 'নিম্ন ঝুঁকি (Low)', 'en': 'Low Risk'},
    ];
    String selectedSeverity = 'High';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (bCtx, setLocal) {
            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 16,
              ),
              child: SizedBox(
                height: MediaQuery.of(sheetContext).size.height * 0.85,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      isBn
                          ? 'জরুরি দুর্যোগ সতর্কতা প্রকাশ'
                          : 'Publish Disaster Alert',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.disasterPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: titleCtrl,
                      decoration: InputDecoration(
                        labelText: isBn
                            ? 'সতর্কতার শিরোনাম (যেমন: আকস্মিক বন্যা)'
                            : 'Alert Title (e.g., Flash Flood)',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: selectedSeverity,
                      decoration: InputDecoration(
                        labelText: isBn ? 'ঝুঁকির মাত্রা' : 'Risk Severity',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        isDense: true,
                      ),
                      items: severityOptions
                          .map(
                            (opt) => DropdownMenuItem<String>(
                              value: opt['value'],
                              child: Text(isBn ? opt['bn']! : opt['en']!),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setLocal(() => selectedSeverity = val);
                        }
                      },
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: selectedZilla,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: isBn ? 'জেলা' : 'District (Zilla)',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              isDense: true,
                            ),
                            items: allZillas
                                .map(
                                  (z) => DropdownMenuItem(
                                    value: z,
                                    child: Text(
                                      z,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setLocal(() {
                                  selectedZilla = val;
                                  upazilas = buildUpazilaList(val);
                                  selectedUpazila = upazilas.first;
                                });
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: upazilas.contains(selectedUpazila)
                                ? selectedUpazila
                                : upazilas.first,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: isBn ? 'উপজেলা' : 'Upazila',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              isDense: true,
                            ),
                            items: upazilas
                                .map(
                                  (u) => DropdownMenuItem(
                                    value: u,
                                    child: Text(
                                      u,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setLocal(() => selectedUpazila = val);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: instructionsCtrl,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: isBn
                            ? 'কৃষকদের জন্য জরুরি করণীয় নির্দেশনা'
                            : 'Emergency Instructions for Farmers',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.disasterPrimary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.add_circle_outline),
                      label: Text(
                        isBn ? 'সতর্কতা প্রকাশ করুন' : 'Publish Alert',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      onPressed: () async {
                        final titleVal = titleCtrl.text.trim();
                        final detailsVal = instructionsCtrl.text.trim();
                        if (titleVal.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                isBn
                                    ? 'সতর্কতার শিরোনাম লিখুন!'
                                    : 'Please enter an alert title!',
                              ),
                            ),
                          );
                          return;
                        }

                        final severityLabel = selectedSeverity == 'High'
                            ? (isBn ? 'উচ্চ ঝুঁকি' : 'High Risk')
                            : (selectedSeverity == 'Medium'
                                  ? (isBn ? 'মাঝারি ঝুঁকি' : 'Medium Risk')
                                  : (isBn ? 'নিম্ন ঝুঁকি' : 'Low Risk'));
                        final areaLabel = '$selectedUpazila, $selectedZilla';
                        final subtitleVal = '$severityLabel • $areaLabel';

                        await FirebaseFirestore.instance
                            .collection('disaster_alerts')
                            .add({
                              'title': titleVal,
                              'severity': selectedSeverity,
                              'zilla': selectedZilla,
                              'upazila': selectedUpazila,
                              'subtitle': subtitleVal,
                              'details': detailsVal,
                              'description': detailsVal,
                              'updatedBy': user.name,
                              'updatedByUid': user.uid,
                              'createdAt': DateTime.now().toIso8601String(),
                            });

                        await _logAdminAction(
                          action: 'ADD_DISASTER_ALERTS',
                          details:
                              '${user.name} published "$titleVal" ($subtitleVal)',
                        );

                        titleCtrl.clear();
                        instructionsCtrl.clear();
                      },
                    ),
                    const Divider(height: 20),
                    Expanded(
                      child: StreamBuilder<QuerySnap>(
                        stream: FirebaseFirestore.instance
                            .collection('disaster_alerts')
                            .orderBy('createdAt', descending: true)
                            .snapshots(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }
                          if (!snapshot.hasData ||
                              snapshot.data!.docs.isEmpty) {
                            return Center(
                              child: Text(
                                isBn
                                    ? 'এখনো কোনো সতর্কতা নেই'
                                    : 'No alerts yet',
                              ),
                            );
                          }

                          final docs = snapshot.data!.docs;
                          return ListView.separated(
                            itemCount: docs.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final doc = docs[index];
                              final data = doc.data();
                              final titleText = (data['title'] ?? '')
                                  .toString();
                              return ListTile(
                                title: Text(
                                  titleText,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                subtitle: Text(
                                  '${data['subtitle'] ?? ''}\n${data['details'] ?? data['description'] ?? ''}\nলেখক/আপডেটকারী: ${data['updatedBy'] ?? 'Admin'}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                isThreeLine: true,
                                trailing: IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.red,
                                  ),
                                  onPressed: () async {
                                    final ok = await _confirmDelete(
                                      context,
                                      isBn,
                                      titleText,
                                    );
                                    if (!ok) return;
                                    await FirebaseFirestore.instance
                                        .collection('disaster_alerts')
                                        .doc(doc.id)
                                        .delete();

                                    await _logAdminAction(
                                      action: 'DELETE_DISASTER_ALERTS',
                                      details:
                                          '${user.name} deleted "$titleText"',
                                    );
                                  },
                                ),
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
          },
        );
      },
    ).whenComplete(() {
      titleCtrl.dispose();
      instructionsCtrl.dispose();
    });
  }

  // কৃষি বিশেষজ্ঞ তালিকা (BdLocations ড্রপডাউনসহ যোগ, এডিট ও ডিলিট)
  void _showExpertManagerSheet(BuildContext context, bool isBn) {
    final collection = FirebaseFirestore.instance.collection(
      'agriculture_experts',
    );

    void openForm({String? docId, FirestoreMap? existing}) {
      final nameCtrl = TextEditingController(
        text: (existing?['name'] ?? '').toString(),
      );
      final roleCtrl = TextEditingController(
        text: (existing?['designation'] ?? '').toString(),
      );
      final phoneCtrl = TextEditingController(
        text: (existing?['phone'] ?? '').toString(),
      );
      final emailCtrl = TextEditingController(
        text: (existing?['email'] ?? '').toString(),
      );
      final addressCtrl = TextEditingController(
        text: (existing?['hospitalAddress'] ?? '').toString(),
      );

      final allZillas = BdLocations.zillas;
      String selectedZilla = (existing?['zilla'] ?? user.zilla).toString();
      if (!allZillas.contains(selectedZilla) && allZillas.isNotEmpty) {
        selectedZilla = allZillas.first;
      }

      List<String> upazilas = BdLocations.getUpazilas(selectedZilla);
      String selectedUpazila = (existing?['upazila'] ?? user.upazila)
          .toString();
      if (!upazilas.contains(selectedUpazila) && upazilas.isNotEmpty) {
        selectedUpazila = upazilas.first;
      }

      showDialog<void>(
        context: context,
        builder: (dCtx) => StatefulBuilder(
          builder: (dCtx, setLocal) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Text(
              docId == null
                  ? (isBn ? 'নতুন কৃষি বিশেষজ্ঞ যোগ করুন' : 'Add Agri Expert')
                  : (isBn ? 'বিশেষজ্ঞের তথ্য এডিট করুন' : 'Edit Agri Expert'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            content: SingleChildScrollView(
              child: SizedBox(
                width: 380,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: InputDecoration(
                        labelText: isBn ? 'বিশেষজ্ঞের নাম *' : 'Name *',
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: roleCtrl,
                      decoration: InputDecoration(
                        labelText: isBn ? 'পদবি' : 'Designation',
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: isBn ? 'মোবাইল নম্বর *' : 'Phone *',
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        labelText: isBn ? 'ইমেইল (Gmail)' : 'Email',
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: selectedZilla,
                      decoration: InputDecoration(
                        labelText: isBn ? 'জেলা *' : 'Zilla *',
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: allZillas
                          .map(
                            (z) => DropdownMenuItem(value: z, child: Text(z)),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setLocal(() {
                            selectedZilla = val;
                            upazilas = BdLocations.getUpazilas(val);
                            selectedUpazila = upazilas.isNotEmpty
                                ? upazilas.first
                                : '';
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: upazilas.contains(selectedUpazila)
                          ? selectedUpazila
                          : (upazilas.isNotEmpty ? upazilas.first : null),
                      decoration: InputDecoration(
                        labelText: isBn ? 'উপজেলা' : 'Upazila',
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: upazilas
                          .map(
                            (u) => DropdownMenuItem(value: u, child: Text(u)),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setLocal(() => selectedUpazila = val);
                        }
                      },
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: addressCtrl,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: isBn
                            ? 'কৃষি হাসপাতালের ঠিকানা'
                            : 'Hospital Address',
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dCtx),
                child: Text(isBn ? 'বাতিল' : 'Cancel'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.irrigationPrimary,
                  foregroundColor: Colors.white,
                ),
                onPressed: () async {
                  final name = nameCtrl.text.trim();
                  final phone = phoneCtrl.text.trim();
                  if (name.isEmpty || phone.isEmpty || selectedZilla.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          isBn
                              ? 'নাম, মোবাইল নম্বর এবং জেলা আবশ্যক!'
                              : 'Name, phone and district are required!',
                        ),
                      ),
                    );
                    return;
                  }

                  final data = <String, dynamic>{
                    'name': name,
                    'designation': roleCtrl.text.trim(),
                    'phone': phone,
                    'email': emailCtrl.text.trim(),
                    'zilla': selectedZilla,
                    'upazila': selectedUpazila,
                    'hospitalAddress': addressCtrl.text.trim(),
                    'updatedBy': user.name,
                    'updatedByUid': user.uid,
                    'createdAt': DateTime.now().toIso8601String(),
                  };

                  if (docId == null) {
                    await collection.add(data);
                    await _logAdminAction(
                      action: 'ADD_EXPERT',
                      details:
                          '${user.name} added expert "$name" ($selectedZilla)',
                    );
                  } else {
                    await collection.doc(docId).update(data);
                    await _logAdminAction(
                      action: 'EDIT_EXPERT',
                      details:
                          '${user.name} updated expert "$name" ($selectedZilla)',
                    );
                  }

                  if (dCtx.mounted) Navigator.pop(dCtx);
                },
                child: Text(isBn ? 'সেভ করুন' : 'Save'),
              ),
            ],
          ),
        ),
      ).then((_) {
        nameCtrl.dispose();
        roleCtrl.dispose();
        phoneCtrl.dispose();
        emailCtrl.dispose();
        addressCtrl.dispose();
      });
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SizedBox(
          height: MediaQuery.of(sheetContext).size.height * 0.82,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        isBn
                            ? 'কৃষি বিশেষজ্ঞ তালিকা আপডেট'
                            : 'Update Specialist Directory',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.irrigationPrimary,
                        ),
                      ),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.irrigationPrimary,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(isBn ? 'নতুন' : 'Add'),
                      onPressed: () => openForm(),
                    ),
                  ],
                ),
                const Divider(height: 20),
                Expanded(
                  child: StreamBuilder<QuerySnap>(
                    stream: collection.snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return Center(
                          child: Text(
                            isBn
                                ? 'Firestore Rules অনুমতি দিন (permission-denied)'
                                : 'Permission denied. Check Firestore Rules.',
                          ),
                        );
                      }
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final docs = snapshot.data?.docs ?? [];
                      if (docs.isEmpty) {
                        return Center(
                          child: Text(
                            isBn
                                ? 'এখনো কোনো বিশেষজ্ঞ নেই'
                                : 'No experts added yet',
                          ),
                        );
                      }
                      return ListView.separated(
                        itemCount: docs.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final doc = docs[index];
                          final d = doc.data();
                          final expertName = (d['name'] ?? '').toString();
                          return ListTile(
                            title: Text(
                              expertName,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(
                              '${d['designation'] ?? ''}\n'
                              '${d['upazila'] ?? ''}, ${d['zilla'] ?? ''}\n'
                              '📞 ${d['phone'] ?? ''} | ✉️ ${d['email'] ?? ''}\n'
                              '🏥 ${d['hospitalAddress'] ?? ''}',
                              style: const TextStyle(fontSize: 12),
                            ),
                            isThreeLine: true,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    color: Colors.blue,
                                  ),
                                  onPressed: () =>
                                      openForm(docId: doc.id, existing: d),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.red,
                                  ),
                                  onPressed: () async {
                                    final ok = await _confirmDelete(
                                      context,
                                      isBn,
                                      expertName,
                                    );
                                    if (!ok) return;
                                    await collection.doc(doc.id).delete();
                                    await _logAdminAction(
                                      action: 'DELETE_EXPERT',
                                      details:
                                          '${user.name} deleted "$expertName"',
                                    );
                                  },
                                ),
                              ],
                            ),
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
      },
    );
  }

  void _showApplicationsSheet(BuildContext context, bool isBn) {
    if (!user.isSuperAdmin) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          initialChildSize: 0.85,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (_, scrollController) {
            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isBn
                        ? 'সাব-অ্যাডমিন আবেদনকারী তালিকা'
                        : 'Sub-Admin Applicants',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.indigo.shade800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isBn
                        ? 'ইন্টারভিউ নিন এবং পরবর্তীতে ডেডিকেটেড প্যানেল থেকে অনুমোদন দিন'
                        : 'Conduct interview & later approve from dedicated panel',
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                  const Divider(height: 20),
                  Expanded(
                    child: StreamBuilder<QuerySnap>(
                      stream: FirebaseFirestore.instance
                          .collection('admin_applications')
                          .orderBy('appliedAt', descending: true)
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                          return Center(
                            child: Text(
                              isBn
                                  ? 'এখনো কোনো আবেদন জমা পড়েনি'
                                  : 'No applications yet',
                            ),
                          );
                        }

                        final apps = snapshot.data!.docs;
                        return ListView.separated(
                          controller: scrollController,
                          itemCount: apps.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final doc = apps[index];
                            final data = doc.data();
                            final String status = data['status'] ?? 'pending';
                            final String applicantEmail = (data['email'] ?? '')
                                .toString();
                            final String photoStr = data['photoBase64'] ?? '';
                            Uint8List? bytes;
                            if (photoStr.isNotEmpty) {
                              try {
                                bytes = base64Decode(photoStr);
                              } catch (_) {}
                            }

                            return Card(
                              elevation: 2,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(14.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 28,
                                          backgroundColor:
                                              Colors.indigo.shade100,
                                          backgroundImage: bytes != null
                                              ? MemoryImage(bytes)
                                              : null,
                                          child: bytes == null
                                              ? const Icon(Icons.person)
                                              : null,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                '${data['name'] ?? ''} (${isBn ? "বয়স" : "Age"}: ${data['age'] ?? '-'})',
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 15,
                                                ),
                                              ),
                                              Text(
                                                '📞 ${data['phone'] ?? ''}',
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              if (applicantEmail.isNotEmpty)
                                                Row(
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        '✉️ $applicantEmail',
                                                        style: TextStyle(
                                                          fontSize: 12,
                                                          color: Colors
                                                              .indigo
                                                              .shade800,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                        ),
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                      ),
                                                    ),
                                                    InkWell(
                                                      onTap: () {
                                                        Clipboard.setData(
                                                          ClipboardData(
                                                            text:
                                                                applicantEmail,
                                                          ),
                                                        );
                                                        ScaffoldMessenger.of(
                                                          context,
                                                        ).showSnackBar(
                                                          SnackBar(
                                                            content: Text(
                                                              isBn
                                                                  ? 'ইমেইল কপি হয়েছে: $applicantEmail'
                                                                  : 'Email copied: $applicantEmail',
                                                            ),
                                                            duration:
                                                                const Duration(
                                                                  seconds: 2,
                                                                ),
                                                          ),
                                                        );
                                                      },
                                                      child: Padding(
                                                        padding:
                                                            const EdgeInsets.symmetric(
                                                              horizontal: 6,
                                                              vertical: 2,
                                                            ),
                                                        child: Icon(
                                                          Icons.copy,
                                                          size: 15,
                                                          color: Colors
                                                              .indigo
                                                              .shade700,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              Text(
                                                '🏠 ${data['address'] ?? ''}',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.black87,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Chip(
                                          label: Text(
                                            status.toUpperCase(),
                                            style: const TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                            ),
                                          ),
                                          backgroundColor: status == 'approved'
                                              ? Colors.green
                                              : (status == 'interview'
                                                    ? Colors.blue
                                                    : (status == 'rejected'
                                                          ? Colors.red
                                                          : Colors.orange)),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      '${isBn ? "অভিজ্ঞতা:" : "Experience:"} ${data['experience'] ?? ''}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.black54,
                                      ),
                                    ),
                                    if ((data['interviewNote'] ?? '')
                                        .toString()
                                        .isNotEmpty) ...[
                                      const SizedBox(height: 6),
                                      Text(
                                        '📅 ${data['interviewNote']}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.blue.shade800,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                    const Divider(height: 16),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 6,
                                      children: [
                                        OutlinedButton.icon(
                                          icon: const Icon(
                                            Icons.video_call,
                                            size: 16,
                                          ),
                                          label: Text(
                                            isBn
                                                ? 'ইন্টারভিউ ডাকুন'
                                                : 'Schedule Interview',
                                            style: const TextStyle(
                                              fontSize: 12,
                                            ),
                                          ),
                                          onPressed: () async {
                                            final noteCtrl =
                                                TextEditingController(
                                                  text:
                                                      data['interviewNote'] ??
                                                      '',
                                                );
                                            try {
                                              final String?
                                              note = await showDialog<String>(
                                                context: context,
                                                builder: (dCtx) => AlertDialog(
                                                  title: Text(
                                                    isBn
                                                        ? 'ইন্টারভিউয়ের সময় ও মাধ্যম'
                                                        : 'Interview Date, Time & Link',
                                                  ),
                                                  content: TextField(
                                                    controller: noteCtrl,
                                                    maxLines: 3,
                                                    decoration: InputDecoration(
                                                      hintText: isBn
                                                          ? 'যেমন: আগামীকাল রাত ৮টায় Google Meet / ইমেইল বা ফোনে ইন্টারভিউ হবে।'
                                                          : 'e.g., Tomorrow at 8:00 PM via Google Meet / Email invite.',
                                                      border:
                                                          const OutlineInputBorder(),
                                                    ),
                                                  ),
                                                  actions: [
                                                    TextButton(
                                                      onPressed: () =>
                                                          Navigator.pop(dCtx),
                                                      child: Text(
                                                        isBn
                                                            ? 'বাতিল'
                                                            : 'Cancel',
                                                      ),
                                                    ),
                                                    ElevatedButton(
                                                      onPressed: () =>
                                                          Navigator.pop(
                                                            dCtx,
                                                            noteCtrl.text
                                                                .trim(),
                                                          ),
                                                      child: Text(
                                                        isBn ? 'পাঠান' : 'Send',
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              );

                                              if (note != null &&
                                                  note.isNotEmpty) {
                                                await FirebaseFirestore.instance
                                                    .collection(
                                                      'admin_applications',
                                                    )
                                                    .doc(doc.id)
                                                    .update({
                                                      'status': 'interview',
                                                      'interviewNote': note,
                                                    });
                                                await _logAdminAction(
                                                  action: 'SCHEDULE_INTERVIEW',
                                                  details:
                                                      'Applicant: ${data['name']} ($applicantEmail) - $note',
                                                );
                                              }
                                            } finally {
                                              noteCtrl.dispose();
                                            }
                                          },
                                        ),
                                        ElevatedButton.icon(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.green,
                                            foregroundColor: Colors.white,
                                          ),
                                          icon: const Icon(
                                            Icons.check,
                                            size: 16,
                                          ),
                                          label: Text(
                                            isBn
                                                ? 'ইন্টারভিউ পাস (শর্টলিস্ট)'
                                                : 'Shortlist Passed',
                                            style: const TextStyle(
                                              fontSize: 12,
                                            ),
                                          ),
                                          onPressed: status == 'approved'
                                              ? null
                                              : () async {
                                                  await FirebaseFirestore
                                                      .instance
                                                      .collection(
                                                        'admin_applications',
                                                      )
                                                      .doc(doc.id)
                                                      .update({
                                                        'status': 'approved',
                                                        'interviewNote': isBn
                                                            ? 'ইন্টারভিউ সফলভাবে সম্পন্ন হয়েছে। অনুগ্রহ করে সাব-অ্যাডমিন অনুমোদন প্যানেল থেকে রোল চালু করুন।'
                                                            : 'Interview passed successfully. Please enable role from Sub-Admin approval panel.',
                                                      });
                                                  await _logAdminAction(
                                                    action:
                                                        'PASSED_INTERVIEW_SHORTLIST',
                                                    details:
                                                        'Applicant: ${data['name']}',
                                                  );
                                                },
                                        ),
                                        TextButton.icon(
                                          style: TextButton.styleFrom(
                                            foregroundColor: Colors.red,
                                          ),
                                          icon: const Icon(
                                            Icons.close,
                                            size: 16,
                                          ),
                                          label: Text(
                                            isBn ? 'বাতিল' : 'Reject',
                                            style: const TextStyle(
                                              fontSize: 12,
                                            ),
                                          ),
                                          onPressed: status == 'rejected'
                                              ? null
                                              : () async {
                                                  await FirebaseFirestore
                                                      .instance
                                                      .collection(
                                                        'admin_applications',
                                                      )
                                                      .doc(doc.id)
                                                      .update({
                                                        'status': 'rejected',
                                                      });
                                                  await _logAdminAction(
                                                    action:
                                                        'REJECT_APPLICATION',
                                                    details:
                                                        'Applicant: ${data['name']}',
                                                  );
                                                },
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showManageUsersSheet(BuildContext context, bool isBn) {
    if (!user.isSuperAdmin) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          initialChildSize: 0.78,
          minChildSize: 0.5,
          maxChildSize: 0.94,
          expand: false,
          builder: (_, scrollController) {
            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isBn
                        ? 'সাব-অ্যাডমিন অনুমোদন ও নিয়ন্ত্রণ'
                        : 'Approve / Manage Sub-Admins',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.deepOrange.shade800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isBn
                        ? 'ইন্টারভিউ সফল হওয়ার পর এখান থেকে সুইচ অন করে সাব-অ্যাডমিন বানিয়ে দিন'
                        : 'Turn on switch here after successful interview to grant Sub-Admin role',
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                  const Divider(height: 20),
                  Expanded(
                    child: StreamBuilder<QuerySnap>(
                      stream: FirebaseFirestore.instance
                          .collection('users')
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                          return Center(
                            child: Text(
                              isBn
                                  ? 'কোনো ব্যবহারকারী পাওয়া যায়নি'
                                  : 'No users found',
                            ),
                          );
                        }

                        final users = snapshot.data!.docs
                            .map((doc) => UserModel.fromMap(doc.data()))
                            .toList();

                        return ListView.separated(
                          controller: scrollController,
                          itemCount: users.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final targetUser = users[index];
                            final bool isSelf = targetUser.uid == user.uid;
                            final bool isTargetSuper = targetUser.isSuperAdmin;

                            return ListTile(
                              leading: CircleAvatar(
                                backgroundColor: isTargetSuper
                                    ? Colors.purple.shade100
                                    : (targetUser.isAdmin
                                          ? Colors.deepOrange.shade100
                                          : AppColors.cropBg),
                                child: Icon(
                                  isTargetSuper
                                      ? Icons.shield
                                      : (targetUser.isAdmin
                                            ? Icons.admin_panel_settings
                                            : Icons.agriculture),
                                  color: isTargetSuper
                                      ? Colors.purple.shade800
                                      : (targetUser.isAdmin
                                            ? Colors.deepOrange.shade700
                                            : AppColors.primaryGreen),
                                ),
                              ),
                              title: Text(
                                '${targetUser.name}${isSelf ? " (You)" : ""}${isTargetSuper ? " [Super Admin]" : ""}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(
                                '${targetUser.union}, ${targetUser.upazila}\n${targetUser.phone.isNotEmpty ? targetUser.phone : targetUser.email}',
                                style: const TextStyle(fontSize: 12),
                              ),
                              isThreeLine: true,
                              trailing: Switch(
                                value: targetUser.isAdmin,
                                activeTrackColor: Colors.deepOrange,
                                onChanged: (isSelf || isTargetSuper)
                                    ? null
                                    : (val) async {
                                        final messenger = ScaffoldMessenger.of(
                                          context,
                                        );
                                        try {
                                          await AuthRepository()
                                              .setUserAdminPrivilege(
                                                currentAdmin: user,
                                                targetUserUid: targetUser.uid,
                                                grantAdmin: val,
                                              );
                                        } catch (e) {
                                          messenger.showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                e.toString().replaceAll(
                                                  'Exception: ',
                                                  '',
                                                ),
                                              ),
                                              backgroundColor:
                                                  Colors.red.shade700,
                                            ),
                                          );
                                        }
                                      },
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showAuditLogsSheet(BuildContext context, bool isBn) {
    if (!user.isSuperAdmin) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          initialChildSize: 0.75,
          minChildSize: 0.5,
          maxChildSize: 0.92,
          expand: false,
          builder: (_, scrollController) {
            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isBn
                        ? 'সিকিউরিটি ও অডিট লগ'
                        : 'Security & Admin Audit Logs',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.purple.shade800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isBn
                        ? 'সাব-অ্যাডমিনদের প্রতিটি কার্যক্রমের অপরিবর্তনীয় রেকর্ড'
                        : 'Immutable log of all admin & sub-admin actions',
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                  const Divider(height: 20),
                  Expanded(
                    child: StreamBuilder<QuerySnap>(
                      stream: FirebaseFirestore.instance
                          .collection('admin_audit_logs')
                          .orderBy('timestamp', descending: true)
                          .limit(50)
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                          return Center(
                            child: Text(
                              isBn
                                  ? 'এখনো কোনো অডিট লগ রেকর্ড হয়নি'
                                  : 'No audit logs recorded yet',
                            ),
                          );
                        }

                        final logs = snapshot.data!.docs;
                        return ListView.separated(
                          controller: scrollController,
                          itemCount: logs.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final data = logs[index].data();
                            return ListTile(
                              leading: CircleAvatar(
                                backgroundColor: Colors.purple.shade50,
                                child: Icon(
                                  Icons.history_edu,
                                  color: Colors.purple.shade700,
                                ),
                              ),
                              title: Text(
                                '${data['actorName'] ?? 'Admin'} (${data['actorRole'] ?? ''}) • ${data['action'] ?? ''}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                              subtitle: Text(
                                '${data['details'] ?? data['targetUid'] ?? ''}\n${data['timestamp'] ?? ''}',
                                style: const TextStyle(fontSize: 11),
                              ),
                              isThreeLine: true,
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showFeatureContentManager({
    required BuildContext context,
    required bool isBn,
    required String collectionName,
    required String titleBn,
    required String titleEn,
    required String field1LabelBn,
    required String field1LabelEn,
    required String field2LabelBn,
    required String field2LabelEn,
    required String field3LabelBn,
    required String field3LabelEn,
    required Color themeColor,
  }) {
    final field1Ctrl = TextEditingController();
    final field2Ctrl = TextEditingController();
    final field3Ctrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 16,
          ),
          child: SizedBox(
            height: MediaQuery.of(sheetContext).size.height * 0.78,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  isBn ? titleBn : titleEn,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: themeColor,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: field1Ctrl,
                  decoration: InputDecoration(
                    labelText: isBn ? field1LabelBn : field1LabelEn,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: field2Ctrl,
                  decoration: InputDecoration(
                    labelText: isBn ? field2LabelBn : field2LabelEn,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: field3Ctrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: isBn ? field3LabelBn : field3LabelEn,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: themeColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.add_circle_outline),
                  label: Text(
                    isBn ? 'নতুন তথ্য যুক্ত করুন' : 'Publish New Entry',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  onPressed: () async {
                    if (field1Ctrl.text.trim().isEmpty ||
                        field2Ctrl.text.trim().isEmpty) {
                      return;
                    }
                    final titleVal = field1Ctrl.text.trim();
                    final subtitleVal = field2Ctrl.text.trim();
                    final detailsVal = field3Ctrl.text.trim();

                    await FirebaseFirestore.instance
                        .collection(collectionName)
                        .add({
                          'title': titleVal,
                          'subtitle': subtitleVal,
                          'details': detailsVal,
                          'description': detailsVal,
                          'zilla': user.zilla,
                          'updatedBy': user.name,
                          'updatedByUid': user.uid,
                          'createdAt': DateTime.now().toIso8601String(),
                        });

                    await _logAdminAction(
                      action: 'ADD_${collectionName.toUpperCase()}',
                      details:
                          '${user.name} (${user.isSuperAdmin ? "SuperAdmin" : "SubAdmin"}) added "$titleVal" ($subtitleVal)',
                    );

                    field1Ctrl.clear();
                    field2Ctrl.clear();
                    field3Ctrl.clear();
                  },
                ),
                const Divider(height: 20),
                Expanded(
                  child: StreamBuilder<QuerySnap>(
                    stream: FirebaseFirestore.instance
                        .collection(collectionName)
                        .orderBy('createdAt', descending: true)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return Center(
                          child: Text(
                            isBn ? 'এখনো কোনো তথ্য নেই' : 'No entries yet',
                          ),
                        );
                      }

                      final docs = snapshot.data!.docs;
                      return ListView.separated(
                        itemCount: docs.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final doc = docs[index];
                          final data = doc.data();
                          final titleText = (data['title'] ?? '').toString();
                          return ListTile(
                            title: Text(
                              titleText,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(
                              '${data['subtitle'] ?? ''}\n${data['details'] ?? data['description'] ?? ''}\nলেখক/আপডেটকারী: ${data['updatedBy'] ?? 'Admin'}',
                              style: const TextStyle(fontSize: 12),
                            ),
                            isThreeLine: true,
                            trailing: IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                              ),
                              onPressed: () async {
                                final ok = await _confirmDelete(
                                  context,
                                  isBn,
                                  titleText,
                                );
                                if (!ok) return;
                                await FirebaseFirestore.instance
                                    .collection(collectionName)
                                    .doc(doc.id)
                                    .delete();

                                await _logAdminAction(
                                  action:
                                      'DELETE_${collectionName.toUpperCase()}',
                                  details: '${user.name} deleted "$titleText"',
                                );
                              },
                            ),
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
      },
    ).whenComplete(() {
      field1Ctrl.dispose();
      field2Ctrl.dispose();
      field3Ctrl.dispose();
    });
  }

  void _handleModuleTap(
    BuildContext context,
    String id,
    bool isBn,
    bool hasDelegatedUserAccess,
  ) {
    if (id == 'user_db_control') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => SuperAdminUserControlScreen(
            currentUser: user,
            hasDelegatedAccess: hasDelegatedUserAccess,
          ),
        ),
      );
    } else if (id == 'applications') {
      _showApplicationsSheet(context, isBn);
    } else if (id == 'users') {
      _showManageUsersSheet(context, isBn);
    } else if (id == 'audit') {
      _showAuditLogsSheet(context, isBn);
    } else if (id == 'market') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              MarketPriceScreen(isBanglaNotifier: isBanglaNotifier, user: user),
        ),
      );
    } else if (id == 'crops') {
      _showFeatureContentManager(
        context: context,
        isBn: isBn,
        collectionName: 'crops_catalog',
        titleBn: 'ফসল ও চাষাবাদ তথ্য ব্যবস্থাপনা',
        titleEn: 'Manage Crops Catalog',
        field1LabelBn: 'ফসলের নাম ও জাত (যেমন: ব্রি ধান-২৮)',
        field1LabelEn: 'Crop Name & Variety',
        field2LabelBn: 'মৌসুম ও সার মাত্রা',
        field2LabelEn: 'Season & Fertilizer Dose',
        field3LabelBn: 'চাষাবাদ ও পরিচর্যার বিস্তারিত নিয়ম',
        field3LabelEn: 'Cultivation & Care Instructions',
        themeColor: AppColors.cropPrimary,
      );
    } else if (id == 'specialist') {
      _showExpertManagerSheet(context, isBn);
    } else if (id == 'knowledge') {
      _showFeatureContentManager(
        context: context,
        isBn: isBn,
        collectionName: 'agriculture_tips',
        titleBn: 'কৃষি জ্ঞানভাণ্ডার ও পরামর্শ যুক্ত করুন',
        titleEn: 'Add Agricultural Knowledge',
        field1LabelBn: 'বিষয়ের শিরোনাম',
        field1LabelEn: 'Topic Title',
        field2LabelBn: 'বিভাগ (যেমন: রোগ দমন / জৈব সার)',
        field2LabelEn: 'Category (e.g., Pest Control / Soil)',
        field3LabelBn: 'বিস্তারিত কৃষি জ্ঞান ও করণীয়',
        field3LabelEn: 'Detailed Knowledge & Action Steps',
        themeColor: AppColors.aiPrimary,
      );
    } else if (id == 'disaster') {
      _showDisasterAlertManagerSheet(context, isBn);
    }
  }

  Widget _buildWelcomeBanner(bool isBn) {
    final bool isSuper = user.isSuperAdmin;
    final List<Color> gradientColors = isSuper
        ? const [Color(0xFF9A3412), Color(0xFFEA580C)]
        : const [Color(0xFF0F766E), Color(0xFF0D9488)];

    Uint8List? photoBytes;
    if (user.photoBase64.isNotEmpty) {
      try {
        photoBytes = base64Decode(user.photoBase64);
      } catch (_) {}
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: gradientColors.last.withValues(alpha: 0.25),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: Colors.white.withValues(alpha: 0.2),
            backgroundImage: photoBytes != null
                ? MemoryImage(photoBytes)
                : null,
            child: photoBytes == null
                ? const Icon(
                    Icons.admin_panel_settings_rounded,
                    color: Colors.white,
                    size: 30,
                  )
                : null,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isBn ? 'স্বাগতম, ${user.name}' : 'Welcome, ${user.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 14,
                      color: Colors.white70,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '${user.union}, ${user.upazila}, ${user.zilla}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: Colors.white70,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: isSuper
                  ? Colors.purple.shade700
                  : Colors.white.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
            ),
            child: Text(
              isSuper ? 'Super Admin' : 'Sub-Admin',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStats(bool isBn, double width, bool canAccessUserDb) {
    final int crossCount = width >= 700 ? 4 : 2;
    return StreamBuilder<QuerySnap>(
      stream: canAccessUserDb
          ? FirebaseFirestore.instance.collection('users').snapshots()
          : null,
      builder: (context, userSnap) {
        final docs = userSnap.data?.docs ?? [];
        final totalUsers = canAccessUserDb ? '${docs.length}' : '-';
        final subAdmins = canAccessUserDb
            ? '${docs.where((d) {
                final m = d.data();
                return m['isAdmin'] == true && m['isSuperAdmin'] != true;
              }).length}'
            : '-';

        return StreamBuilder<QuerySnap>(
          stream: user.isSuperAdmin
              ? FirebaseFirestore.instance
                    .collection('admin_applications')
                    .where('status', isEqualTo: 'pending')
                    .snapshots()
              : null,
          builder: (context, appSnap) {
            final pendingApps = user.isSuperAdmin
                ? '${appSnap.data?.docs.length ?? 0}'
                : '-';

            return StreamBuilder<QuerySnap>(
              stream: FirebaseFirestore.instance
                  .collection('disaster_alerts')
                  .snapshots(),
              builder: (context, alertSnap) {
                final alerts = '${alertSnap.data?.docs.length ?? 0}';

                final stats = [
                  _StatItem(
                    label: isBn ? 'মোট ইউজার' : 'Total Users',
                    value: totalUsers,
                    icon: Icons.people_alt_rounded,
                    color: const Color(0xFF15803D),
                    bg: const Color(0xFFDCFCE7),
                  ),
                  _StatItem(
                    label: isBn ? 'সাব-অ্যাডমিন' : 'Sub-Admins',
                    value: subAdmins,
                    icon: Icons.verified_user_rounded,
                    color: const Color(0xFF0F766E),
                    bg: const Color(0xFFCCFBF1),
                  ),
                  _StatItem(
                    label: isBn ? 'পেন্ডিং আবেদন' : 'Pending Apps',
                    value: pendingApps,
                    icon: Icons.pending_actions_rounded,
                    color: const Color(0xFF4F46E5),
                    bg: const Color(0xFFE0E7FF),
                  ),
                  _StatItem(
                    label: isBn ? 'সক্রিয় সতর্কতা' : 'Active Alerts',
                    value: alerts,
                    icon: Icons.warning_amber_rounded,
                    color: const Color(0xFFDC2626),
                    bg: const Color(0xFFFEE2E2),
                  ),
                ];

                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: stats.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossCount,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    mainAxisExtent: 82,
                  ),
                  itemBuilder: (context, index) {
                    final s = stats[index];
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(9),
                            decoration: BoxDecoration(
                              color: s.bg,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(s.icon, color: s.color, size: 22),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  s.value,
                                  style: const TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                                Text(
                                  s.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: Colors.grey.shade600,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildModuleSection({
    required BuildContext context,
    required String title,
    required List<AdminCardMap> modules,
    required bool isBn,
    required bool hasDelegatedUserAccess,
    required int crossAxisCount,
  }) {
    if (modules.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E293B),
            ),
          ),
        ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: modules.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: crossAxisCount == 1 ? 84 : 96,
          ),
          itemBuilder: (context, index) {
            final item = modules[index];
            final Color color = item['color'] as Color;
            final Color bg = item['bg'] as Color;
            final String id = item['id'] as String;

            return InkWell(
              onTap: () =>
                  _handleModuleTap(context, id, isBn, hasDelegatedUserAccess),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: id == 'disaster'
                        ? Colors.red.shade200
                        : const Color(0xFFE2E8F0),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        item['icon'] as IconData,
                        color: color,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            isBn
                                ? item['titleBn'] as String
                                : item['titleEn'] as String,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0F172A),
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            isBn
                                ? item['subtitleBn'] as String
                                : item['subtitleEn'] as String,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: Colors.grey.shade600,
                              height: 1.25,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 14,
                      color: Colors.grey.shade400,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: isBanglaNotifier,
      builder: (context, isBn, _) {
        return StreamBuilder<DocSnap>(
          stream: FirebaseFirestore.instance
              .collection('admin_permissions')
              .doc(user.uid)
              .snapshots(),
          builder: (context, permSnapshot) {
            final bool hasDelegatedUserAccess =
                permSnapshot.data?.data()?['canManageUsers'] == true;
            final bool canAccessUserDb =
                user.isSuperAdmin || hasDelegatedUserAccess;

            final contentModules = <AdminCardMap>[
              {
                'id': 'market',
                'titleBn': 'বাজারদর আপডেট',
                'titleEn': 'Update Market Price',
                'subtitleBn': 'ইউনিয়ন/উপজেলা/জেলা ভিত্তিক দাম যোগ করুন',
                'subtitleEn': 'Add Union/Upazila/Zilla crop prices',
                'icon': Icons.price_change_rounded,
                'color': AppColors.marketPrimary,
                'bg': AppColors.marketBg,
              },
              {
                'id': 'crops',
                'titleBn': 'ফসল ও চাষাবাদ ব্যবস্থাপনা',
                'titleEn': 'Manage Crops Catalog',
                'subtitleBn': 'নতুন ফসলের জাত, সার ও চাষের নিয়ম যোগ করুন',
                'subtitleEn':
                    'Add crop varieties, fertilizer & cultivation guides',
                'icon': Icons.grass_rounded,
                'color': AppColors.cropPrimary,
                'bg': AppColors.cropBg,
              },
              {
                'id': 'specialist',
                'titleBn': 'কৃষি বিশেষজ্ঞ তালিকা',
                'titleEn': 'Specialist Directory',
                'subtitleBn': 'কৃষি অফিসার ও বিশেষজ্ঞদের তথ্য আপডেট করুন',
                'subtitleEn':
                    'Update agriculture officer & specialist contacts',
                'icon': Icons.support_agent_rounded,
                'color': AppColors.irrigationPrimary,
                'bg': AppColors.irrigationBg,
              },
              {
                'id': 'knowledge',
                'titleBn': 'কৃষি জ্ঞানভাণ্ডার ও টিপস',
                'titleEn': 'Manage Knowledge Hub',
                'subtitleBn':
                    'কৃষি বিষয়ক নানা জ্ঞান, রোগ-বালাই ও পরামর্শ যোগ করুন',
                'subtitleEn': 'Publish farming tips, disease care & guides',
                'icon': Icons.menu_book_rounded,
                'color': AppColors.aiPrimary,
                'bg': AppColors.aiBg,
              },
            ];

            final securityModules = <AdminCardMap>[
              {
                'id': 'disaster',
                'titleBn': 'দুর্যোগ সতর্কতা প্রকাশ',
                'titleEn': 'Publish Disaster Alert',
                'subtitleBn': 'বন্যা, ঝড় বা পোকামাকড়ের জরুরি সতর্কবার্তা',
                'subtitleEn': 'Broadcast flood, storm or pest alerts',
                'icon': Icons.campaign_rounded,
                'color': AppColors.disasterPrimary,
                'bg': AppColors.disasterBg,
              },
              if (canAccessUserDb)
                {
                  'id': 'user_db_control',
                  'titleBn': 'ইউজার ডাটাবেস ও থ্রেট কন্ট্রোল',
                  'titleEn': 'User DB & Threat Control',
                  'subtitleBn': 'ইউজার তথ্য, আপডেট/রিমুভ লগ, ব্লক ও অনুমতি',
                  'subtitleEn':
                      'Manage users, activity logs, threat block & permissions',
                  'icon': Icons.security_rounded,
                  'color': Colors.red.shade700,
                  'bg': Colors.red.shade50,
                },
              if (user.isSuperAdmin)
                {
                  'id': 'audit',
                  'titleBn': 'সিকিউরিটি ও অডিট লগ',
                  'titleEn': 'Security & Audit Logs',
                  'subtitleBn': 'সাব-অ্যাডমিনদের সকল কার্যক্রমের রেকর্ড দেখুন',
                  'subtitleEn': 'Monitor all content changes by Sub-Admins',
                  'icon': Icons.history_edu_rounded,
                  'color': Colors.purple.shade700,
                  'bg': Colors.purple.shade50,
                },
            ];

            final teamModules = <AdminCardMap>[
              if (user.isSuperAdmin) ...[
                {
                  'id': 'applications',
                  'titleBn': 'সাব-অ্যাডমিন আবেদন ও ইন্টারভিউ',
                  'titleEn': 'Sub-Admin Applications',
                  'subtitleBn':
                      'ছবি, বয়স, ইমেইল ও ঠিকানা দেখে ইন্টারভিউ ডাকুন',
                  'subtitleEn': 'Review photo, age, email & schedule interview',
                  'icon': Icons.assignment_ind_rounded,
                  'color': Colors.indigo.shade700,
                  'bg': Colors.indigo.shade50,
                },
                {
                  'id': 'users',
                  'titleBn': 'সাব-অ্যাডমিন অনুমোদন',
                  'titleEn': 'Manage Sub-Admins',
                  'subtitleBn': 'নতুন সাব-অ্যাডমিন অনুমোদন বা বাতিল করুন',
                  'subtitleEn': 'Grant or revoke Sub-Admin privileges',
                  'icon': Icons.verified_user_rounded,
                  'color': Colors.deepOrange.shade700,
                  'bg': Colors.deepOrange.shade50,
                },
              ],
            ];

            return Scaffold(
              backgroundColor: const Color(0xFFF8FAFC),
              appBar: AppBar(
                elevation: 0,
                backgroundColor: user.isSuperAdmin
                    ? const Color(0xFF9A3412)
                    : _subAdminPrimary,
                foregroundColor: Colors.white,
                title: Text(
                  user.isSuperAdmin
                      ? (isBn ? 'সুপার অ্যাডমিন প্যানেল' : 'Super Admin Panel')
                      : (isBn
                            ? 'অ্যাডমিন কন্ট্রোল প্যানেল'
                            : 'Admin Control Panel'),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              drawer: AppDrawer(
                isBanglaNotifier: isBanglaNotifier,
                user: user,
                selectedIndex: 0,
                onSelectFeature: (_) {},
              ),
              body: LayoutBuilder(
                builder: (context, constraints) {
                  final double width = constraints.maxWidth;
                  final int moduleColumns = width >= 980
                      ? 3
                      : (width >= 600 ? 2 : 1);

                  return SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: width >= 700 ? 24 : 16,
                      vertical: 16,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1120),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildWelcomeBanner(isBn),
                            const SizedBox(height: 16),
                            _buildQuickStats(isBn, width, canAccessUserDb),
                            const SizedBox(height: 22),
                            _buildModuleSection(
                              context: context,
                              title: isBn
                                  ? 'কন্টেন্ট ও কৃষি ব্যবস্থাপনা'
                                  : 'Content & Agriculture',
                              modules: contentModules,
                              isBn: isBn,
                              hasDelegatedUserAccess: hasDelegatedUserAccess,
                              crossAxisCount: moduleColumns,
                            ),
                            const SizedBox(height: 20),
                            _buildModuleSection(
                              context: context,
                              title: isBn
                                  ? 'জরুরি ও নিরাপত্তা'
                                  : 'Emergency & Security',
                              modules: securityModules,
                              isBn: isBn,
                              hasDelegatedUserAccess: hasDelegatedUserAccess,
                              crossAxisCount: moduleColumns,
                            ),
                            if (teamModules.isNotEmpty) ...[
                              const SizedBox(height: 20),
                              _buildModuleSection(
                                context: context,
                                title: isBn
                                    ? 'টিম ও অনুমোদন'
                                    : 'Team & Approvals',
                                modules: teamModules,
                                isBn: isBn,
                                hasDelegatedUserAccess: hasDelegatedUserAccess,
                                crossAxisCount: moduleColumns,
                              ),
                            ],
                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
                    ),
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

class _StatItem {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color bg;

  const _StatItem({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.bg,
  });
}
