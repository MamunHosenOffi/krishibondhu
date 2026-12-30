import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/bd_locations.dart';
import '../../authentication/models/user_model.dart';

class SpecialistContactScreen extends StatefulWidget {
  final ValueNotifier<bool> isBanglaNotifier;
  final UserModel user;

  const SpecialistContactScreen({
    super.key,
    required this.isBanglaNotifier,
    required this.user,
  });

  @override
  State<SpecialistContactScreen> createState() =>
      _SpecialistContactScreenState();
}

class _SpecialistContactScreenState extends State<SpecialistContactScreen> {
  final _collection = FirebaseFirestore.instance.collection(
    'agriculture_experts',
  );
  late String _selectedZilla;

  bool get _canManage => widget.user.isAdmin || widget.user.isSuperAdmin;

  @override
  void initState() {
    super.initState();
    final all = ['All', ...BdLocations.zillas];
    _selectedZilla = all.contains(widget.user.zilla)
        ? widget.user.zilla
        : 'All';
  }

  Future<void> _launchContact(String scheme, String value, bool isBn) async {
    final ok = await launchUrl(Uri(scheme: scheme, path: value));
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isBn ? 'খোলা যায়নি: $value' : 'Could not open: $value',
          ),
        ),
      );
    }
  }

  void _openExpertForm({
    required bool isBn,
    String? docId,
    Map<String, dynamic>? existing,
  }) {
    if (!_canManage) return;
    showDialog<void>(
      context: context,
      builder: (_) => _ExpertFormDialog(
        isBn: isBn,
        collection: _collection,
        docId: docId,
        existing: existing,
      ),
    );
  }

  Future<void> _deleteExpert(String docId, bool isBn) async {
    if (!_canManage) return;
    try {
      await _collection.doc(docId).delete();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isBn ? 'মুছে ফেলা যায়নি: $e' : 'Delete failed: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final filterZillas = ['All', ...BdLocations.zillas];

    return ValueListenableBuilder<bool>(
      valueListenable: widget.isBanglaNotifier,
      builder: (context, isBn, _) {
        Query query = _collection;
        if (_selectedZilla != 'All') {
          query = query.where('zilla', isEqualTo: _selectedZilla);
        }

        return Scaffold(
          backgroundColor: const Color(0xFFF6F9F7),
          appBar: AppBar(
            backgroundColor: const Color(0xFF0F766E),
            foregroundColor: Colors.white,
            title: Text(
              isBn ? 'কৃষি বিশেষজ্ঞ তালিকা' : 'Agri Experts',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ),
          floatingActionButton: _canManage
              ? FloatingActionButton.extended(
                  backgroundColor: const Color(0xFF0F766E),
                  foregroundColor: Colors.white,
                  onPressed: () => _openExpertForm(isBn: isBn),
                  icon: const Icon(Icons.add),
                  label: Text(isBn ? 'নতুন যোগ করুন' : 'Add Expert'),
                )
              : null,
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedZilla,
                  decoration: InputDecoration(
                    labelText: isBn ? 'জেলা নির্বাচন করুন' : 'Select District',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    isDense: true,
                  ),
                  items: filterZillas
                      .map(
                        (z) => DropdownMenuItem<String>(
                          value: z,
                          child: Text(
                            z == 'All'
                                ? (isBn ? 'সকল জেলা (All)' : 'All Districts')
                                : z,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedZilla = val);
                  },
                ),
              ),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: query.snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Text(
                          isBn
                              ? 'তথ্য লোড করা যায়নি।'
                              : 'Failed to load experts.',
                          style: TextStyle(color: Colors.red.shade700),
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
                              ? 'কোনো বিশেষজ্ঞের তথ্য পাওয়া যায়নি।'
                              : 'No agriculture experts found.',
                          style: TextStyle(color: Colors.grey.shade700),
                        ),
                      );
                    }

                    return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(14, 8, 14, 88),
                      itemCount: docs.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final doc = docs[i];
                        final raw = doc.data();
                        final d = raw is Map<String, dynamic>
                            ? raw
                            : <String, dynamic>{};

                        final name =
                            (isBn
                                    ? (d['nameBn'] ?? d['name'] ?? '')
                                    : (d['nameEn'] ?? d['name'] ?? ''))
                                .toString();
                        final role =
                            (isBn
                                    ? (d['roleBn'] ??
                                          d['designation'] ??
                                          'কৃষি বিশেষজ্ঞ')
                                    : (d['roleEn'] ??
                                          d['designation'] ??
                                          'Agri Specialist'))
                                .toString();
                        final phone = (d['phone'] ?? '').toString();
                        final email = (d['email'] ?? '').toString();
                        final loc = '${d['upazila'] ?? ''}, ${d['zilla'] ?? ''}'
                            .replaceAll(RegExp(r'^, |, $'), '');
                        final address =
                            (isBn
                                    ? (d['addressBn'] ??
                                          d['hospitalAddress'] ??
                                          d['address'] ??
                                          '')
                                    : (d['addressEn'] ??
                                          d['hospitalAddress'] ??
                                          d['address'] ??
                                          ''))
                                .toString();

                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFCDE9D5)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const CircleAvatar(
                                    backgroundColor: Color(0xFFCCFBF1),
                                    child: Icon(
                                      Icons.support_agent,
                                      color: Color(0xFF0F766E),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                          ),
                                        ),
                                        Text(
                                          '$role${loc.isNotEmpty ? ' • $loc' : ''}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.green.shade800,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (_canManage) ...[
                                    IconButton(
                                      icon: const Icon(
                                        Icons.edit,
                                        color: Colors.blue,
                                        size: 20,
                                      ),
                                      onPressed: () => _openExpertForm(
                                        isBn: isBn,
                                        docId: doc.id,
                                        existing: d,
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete,
                                        color: Colors.red,
                                        size: 20,
                                      ),
                                      onPressed: () =>
                                          _deleteExpert(doc.id, isBn),
                                    ),
                                  ],
                                ],
                              ),
                              const Divider(height: 16),
                              if (phone.isNotEmpty)
                                InkWell(
                                  onTap: () =>
                                      _launchContact('tel', phone, isBn),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.phone,
                                        size: 16,
                                        color: Color(0xFF14532D),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        phone,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: Colors.blue,
                                          decoration: TextDecoration.underline,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              if (email.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                InkWell(
                                  onTap: () =>
                                      _launchContact('mailto', email, isBn),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.email_outlined,
                                        size: 16,
                                        color: Color(0xFF14532D),
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          email,
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              if (address.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(
                                      Icons.local_hospital_outlined,
                                      size: 16,
                                      color: Color(0xFFDC2626),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        address,
                                        style: const TextStyle(fontSize: 12.5),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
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
        );
      },
    );
  }
}

class _ExpertFormDialog extends StatefulWidget {
  final bool isBn;
  final dynamic collection;
  final String? docId;
  final Map<String, dynamic>? existing;

  const _ExpertFormDialog({
    required this.isBn,
    required this.collection,
    this.docId,
    this.existing,
  });

  @override
  State<_ExpertFormDialog> createState() => _ExpertFormDialogState();
}

class _ExpertFormDialogState extends State<_ExpertFormDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _roleCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _zillaCtrl;
  late final TextEditingController _upazilaCtrl;
  late final TextEditingController _addressCtrl;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: (e?['name'] ?? '').toString());
    _roleCtrl = TextEditingController(
      text: (e?['designation'] ?? '').toString(),
    );
    _phoneCtrl = TextEditingController(text: (e?['phone'] ?? '').toString());
    _emailCtrl = TextEditingController(text: (e?['email'] ?? '').toString());
    _zillaCtrl = TextEditingController(text: (e?['zilla'] ?? '').toString());
    _upazilaCtrl = TextEditingController(
      text: (e?['upazila'] ?? '').toString(),
    );
    _addressCtrl = TextEditingController(
      text: (e?['hospitalAddress'] ?? '').toString(),
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _roleCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _zillaCtrl.dispose();
    _upazilaCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final isBn = widget.isBn;
    final name = _nameCtrl.text.trim();
    final phone = _phoneCtrl.text.trim();
    final zilla = _zillaCtrl.text.trim();

    if (name.isEmpty || phone.isEmpty || zilla.isEmpty) {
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

    setState(() => _isSaving = true);
    final data = <String, dynamic>{
      'name': name,
      'designation': _roleCtrl.text.trim(),
      'phone': phone,
      'email': _emailCtrl.text.trim(),
      'zilla': zilla,
      'upazila': _upazilaCtrl.text.trim(),
      'hospitalAddress': _addressCtrl.text.trim(),
      'updatedAt': DateTime.now().toIso8601String(),
    };

    try {
      if (widget.docId == null) {
        await widget.collection.add(data);
      } else {
        await widget.collection.doc(widget.docId).update(data);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isBn ? 'সেভ করা যায়নি: $e' : 'Save failed: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isBn = widget.isBn;
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        widget.docId == null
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
                controller: _nameCtrl,
                decoration: InputDecoration(
                  labelText: isBn ? 'বিশেষজ্ঞের নাম *' : 'Expert Name *',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _roleCtrl,
                decoration: InputDecoration(
                  labelText: isBn ? 'পদবি' : 'Designation',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: isBn ? 'মোবাইল নম্বর *' : 'Phone Number *',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: isBn ? 'ইমেইল (Gmail)' : 'Email (Gmail)',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _zillaCtrl,
                decoration: InputDecoration(
                  labelText: isBn ? 'জেলা *' : 'District (Zilla) *',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _upazilaCtrl,
                decoration: InputDecoration(
                  labelText: isBn ? 'উপজেলা' : 'Upazila',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _addressCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: isBn
                      ? 'কৃষি হাসপাতালের ঠিকানা'
                      : 'Agri Hospital Address',
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: Text(isBn ? 'বাতিল' : 'Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF0F766E),
            foregroundColor: Colors.white,
          ),
          onPressed: _isSaving ? null : _save,
          child: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(isBn ? 'সেভ করুন' : 'Save'),
        ),
      ],
    );
  }
}
