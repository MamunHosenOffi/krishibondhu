import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../../core/constants/bd_locations.dart';
import '../../authentication/models/user_model.dart';

class DisasterAlertPublishDialog extends StatefulWidget {
  final ValueNotifier<bool> isBanglaNotifier;
  final UserModel user;
  final bool lockToUserArea; // Sub-Admin চাইলে true দিতে পারো

  const DisasterAlertPublishDialog({
    super.key,
    required this.isBanglaNotifier,
    required this.user,
    this.lockToUserArea = false,
  });

  static Future<void> show(
    BuildContext context, {
    required ValueNotifier<bool> isBanglaNotifier,
    required UserModel user,
    bool lockToUserArea = false,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => DisasterAlertPublishDialog(
        isBanglaNotifier: isBanglaNotifier,
        user: user,
        lockToUserArea: lockToUserArea,
      ),
    );
  }

  @override
  State<DisasterAlertPublishDialog> createState() =>
      _DisasterAlertPublishDialogState();
}

class _DisasterAlertPublishDialogState
    extends State<DisasterAlertPublishDialog> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _customUpazilaCtrl = TextEditingController();

  late String _targetScope; // 'all' | 'zilla' | 'upazila'
  late String _selectedZilla;
  String _selectedUpazila = 'All';
  String _severity = 'উচ্চ (High)';
  bool _isSaving = false;

  static const _severities = [
    'নিম্ন (Low)',
    'মাঝারি (Medium)',
    'উচ্চ (High)',
    'চরম (Critical)',
  ];

  @override
  void initState() {
    super.initState();
    final zillas = BdLocations.zillas;
    final userZilla = widget.user.zilla.trim();
    final userUpazila = widget.user.upazila.trim();

    _selectedZilla = zillas.contains(userZilla)
        ? userZilla
        : (zillas.isNotEmpty ? zillas.first : 'Dhaka');

    final upazilas = _upazilasFor(_selectedZilla);
    if (userUpazila.isNotEmpty && upazilas.contains(userUpazila)) {
      _selectedUpazila = userUpazila;
    } else if (userUpazila.isNotEmpty) {
      _selectedUpazila = 'Other';
      _customUpazilaCtrl.text = userUpazila;
    }

    if (widget.lockToUserArea && !widget.user.isSuperAdmin) {
      _targetScope = userUpazila.isNotEmpty ? 'upazila' : 'zilla';
    } else {
      _targetScope = 'zilla';
    }
  }

  List<String> _upazilasFor(String zilla) {
    try {
      final dynamic loc = BdLocations;
      final res = loc.upazilasByZilla(zilla);
      if (res is List) {
        return res.map((e) => e.toString()).toList();
      }
    } catch (_) {}
    return const [];
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _customUpazilaCtrl.dispose();
    super.dispose();
  }

  Future<void> _publish(bool isBn) async {
    final title = _titleCtrl.text.trim();
    final desc = _descCtrl.text.trim();

    if (title.isEmpty || desc.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isBn
                ? 'শিরোনাম ও নির্দেশনা আবশ্যক!'
                : 'Title and instructions are required!',
          ),
        ),
      );
      return;
    }

    final upazilas = _upazilasFor(_selectedZilla);
    String upazilaValue = 'All';
    if (_targetScope == 'upazila') {
      if (_selectedUpazila == 'Other' || upazilas.isEmpty) {
        upazilaValue = _customUpazilaCtrl.text.trim();
        if (upazilaValue.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isBn ? 'উপজেলার নাম লিখুন!' : 'Please enter upazila name!',
              ),
            ),
          );
          return;
        }
      } else {
        upazilaValue = _selectedUpazila;
      }
    }

    final zillaValue = _targetScope == 'all' ? 'All' : _selectedZilla;
    final areaLabel = _targetScope == 'all'
        ? (isBn ? 'সকল জেলা ও উপজেলা' : 'All Districts & Upazilas')
        : (_targetScope == 'upazila'
              ? '$upazilaValue, $zillaValue'
              : '$zillaValue (সকল উপজেলা)');

    setState(() => _isSaving = true);
    try {
      await FirebaseFirestore.instance.collection('disaster_alerts').add({
        'title': title,
        'titleBn': title,
        'description': desc,
        'descriptionBn': desc,
        'severity': _severity,
        'area': '$_severity • $areaLabel',
        'targetScope': _targetScope,
        'zilla': zillaValue,
        'upazila': upazilaValue,
        'authorName': widget.user.name,
        'authorUid': widget.user.uid,
        'authorRole': widget.user.isSuperAdmin ? 'Super Admin' : 'Sub Admin',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isBn
                ? 'দুর্যোগ সতর্কতা প্রকাশ করা হয়েছে ($areaLabel)'
                : 'Disaster alert published ($areaLabel)',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(isBn ? 'ব্যর্থ হয়েছে: $e' : 'Failed: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: widget.isBanglaNotifier,
      builder: (context, isBn, _) {
        final zillas = BdLocations.zillas;
        final upazilas = _upazilasFor(_selectedZilla);
        final canPickAnyScope =
            widget.user.isSuperAdmin || !widget.lockToUserArea;
        final canPickZilla = widget.user.isSuperAdmin || !widget.lockToUserArea;

        return Dialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 24,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: Color(0xFFDC2626),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          isBn
                              ? 'জরুরি দুর্যোগ সতর্কতা প্রকাশ'
                              : 'Publish Disaster Alert',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: _isSaving
                            ? null
                            : () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // শিরোনাম
                  TextField(
                    controller: _titleCtrl,
                    decoration: InputDecoration(
                      hintText: isBn
                          ? 'সতর্কতার শিরোনাম (যেমন: আকস্মিক বন্যা)'
                          : 'Alert title (e.g. Flash Flood)',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // ঝুঁকির মাত্রা
                  DropdownButtonFormField<String>(
                    initialValue: _severity,
                    decoration: InputDecoration(
                      labelText: isBn ? 'ঝুঁকির মাত্রা' : 'Severity',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    items: _severities
                        .map(
                          (s) => DropdownMenuItem<String>(
                            value: s,
                            child: Text(s),
                          ),
                        )
                        .toList(),
                    onChanged: _isSaving
                        ? null
                        : (v) {
                            if (v != null) setState(() => _severity = v);
                          },
                  ),
                  const SizedBox(height: 12),

                  // টার্গেট স্কোপ (সকল / জেলা / উপজেলা)
                  DropdownButtonFormField<String>(
                    initialValue: _targetScope,
                    decoration: InputDecoration(
                      labelText: isBn ? 'কার জন্য সতর্কতা?' : 'Target Scope',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    items: [
                      if (canPickAnyScope)
                        DropdownMenuItem(
                          value: 'all',
                          child: Text(
                            isBn
                                ? 'সকল জেলা ও উপজেলা (All)'
                                : 'All Districts & Upazilas',
                          ),
                        ),
                      DropdownMenuItem(
                        value: 'zilla',
                        child: Text(
                          isBn ? 'নির্দিষ্ট জেলা' : 'Specific District',
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'upazila',
                        child: Text(
                          isBn ? 'নির্দিষ্ট উপজেলা' : 'Specific Upazila',
                        ),
                      ),
                    ],
                    onChanged: _isSaving
                        ? null
                        : (v) {
                            if (v != null) setState(() => _targetScope = v);
                          },
                  ),

                  // জেলা ড্রপডাউন
                  if (_targetScope != 'all') ...[
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedZilla,
                      decoration: InputDecoration(
                        labelText: isBn ? 'জেলা (Zilla)' : 'District (Zilla)',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      items: zillas
                          .map(
                            (z) => DropdownMenuItem<String>(
                              value: z,
                              child: Text(z),
                            ),
                          )
                          .toList(),
                      onChanged: (!_isSaving && canPickZilla)
                          ? (v) {
                              if (v == null) return;
                              setState(() {
                                _selectedZilla = v;
                                _selectedUpazila = 'All';
                              });
                            }
                          : null,
                    ),
                  ],

                  // উপজেলা ড্রপডাউন / ইনপুট
                  if (_targetScope == 'upazila') ...[
                    const SizedBox(height: 12),
                    if (upazilas.isNotEmpty)
                      DropdownButtonFormField<String>(
                        initialValue:
                            (upazilas.contains(_selectedUpazila) ||
                                _selectedUpazila == 'Other')
                            ? _selectedUpazila
                            : 'Other',
                        decoration: InputDecoration(
                          labelText: isBn ? 'উপজেলা (Upazila)' : 'Upazila',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        items: [
                          ...upazilas.map(
                            (u) => DropdownMenuItem<String>(
                              value: u,
                              child: Text(u),
                            ),
                          ),
                          DropdownMenuItem<String>(
                            value: 'Other',
                            child: Text(isBn ? 'অন্যান্য / লিখুন' : 'Other'),
                          ),
                        ],
                        onChanged: _isSaving
                            ? null
                            : (v) {
                                if (v != null) {
                                  setState(() => _selectedUpazila = v);
                                }
                              },
                      ),
                    if (upazilas.isEmpty || _selectedUpazila == 'Other') ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: _customUpazilaCtrl,
                        decoration: InputDecoration(
                          hintText: isBn
                              ? 'উপজেলার নাম লিখুন'
                              : 'Enter upazila name',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ],
                  ],

                  const SizedBox(height: 12),

                  // নির্দেশনা
                  TextField(
                    controller: _descCtrl,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: isBn
                          ? 'কৃষকদের জন্য জরুরি করণীয় নির্দেশনা'
                          : 'Urgent instructions for farmers',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFDC2626),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: _isSaving ? null : () => _publish(isBn),
                    icon: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.add_circle_outline),
                    label: Text(
                      isBn ? 'নতুন তথ্য যুক্ত করুন' : 'Publish Alert',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
