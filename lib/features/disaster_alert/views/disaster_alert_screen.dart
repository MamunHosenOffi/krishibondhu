import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../../core/constants/bd_locations.dart';
import '../../authentication/models/user_model.dart';

typedef AppMap = Map<String, dynamic>;
typedef AlertQuery = Query<AppMap>;
typedef AlertSnapshot = QuerySnapshot<AppMap>;

class DisasterAlertScreen extends StatefulWidget {
  final ValueNotifier<bool> isBanglaNotifier;
  final UserModel user;

  const DisasterAlertScreen({
    super.key,
    required this.isBanglaNotifier,
    required this.user,
  });

  @override
  State<DisasterAlertScreen> createState() => _DisasterAlertScreenState();
}

class _DisasterAlertScreenState extends State<DisasterAlertScreen> {
  final _collection = FirebaseFirestore.instance.collection('disaster_alerts');
  late String _selectedZilla;
  late Stream<AlertSnapshot> _alertsStream;

  bool get _canManage => widget.user.isAdmin || widget.user.isSuperAdmin;

  @override
  void initState() {
    super.initState();
    final userZilla = widget.user.zilla.trim();
    _selectedZilla = userZilla.isNotEmpty ? userZilla : 'All';
    _alertsStream = _buildQuery().snapshots();
  }

  AlertQuery _buildQuery() {
    if (_selectedZilla == 'All') {
      return _collection.orderBy('createdAt', descending: true).limit(40);
    }
    return _collection.where('zilla', whereIn: ['All', _selectedZilla]);
  }

  void _updateZillaFilter(String zilla) {
    if (_selectedZilla == zilla) return;
    setState(() {
      _selectedZilla = zilla;
      _alertsStream = _buildQuery().snapshots();
    });
  }

  DateTime? _parseDate(dynamic raw) {
    if (raw == null) return null;
    if (raw is Timestamp) return raw.toDate();
    return DateTime.tryParse(raw.toString());
  }

  Future<void> _deleteAlert(String docId, bool isBn) async {
    if (!_canManage) return;
    try {
      await _collection.doc(docId).delete();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isBn ? 'সতর্কবার্তা মুছে ফেলা হয়েছে।' : 'Alert deleted.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isBn ? 'মুছে ফেলা যায়নি: $e' : 'Delete failed: $e'),
        ),
      );
    }
  }

  void _openAlertForm({required bool isBn, String? docId, AppMap? existing}) {
    if (!_canManage) return;
    showDialog<void>(
      context: context,
      builder: (_) => _AlertFormDialog(
        isBn: isBn,
        collection: _collection,
        defaultZilla: widget.user.zilla,
        defaultUpazila: widget.user.upazila,
        actorUid: widget.user.uid,
        docId: docId,
        existing: existing,
      ),
    );
  }

  Color _severityColor(String severity) {
    switch (severity.toLowerCase()) {
      case 'critical':
        return const Color(0xFF991B1B);
      case 'high':
        return const Color(0xFFDC2626);
      case 'medium':
        return const Color(0xFFD97706);
      default:
        return const Color(0xFF0F766E);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: widget.isBanglaNotifier,
      builder: (context, isBn, _) {
        final zillaOptions = <String>{'All', ...BdLocations.zillas}.toList();
        if (!zillaOptions.contains(_selectedZilla)) {
          _selectedZilla = 'All';
          _alertsStream = _buildQuery().snapshots();
        }

        return Scaffold(
          backgroundColor: const Color(0xFFF6F9F7),
          appBar: AppBar(
            backgroundColor: const Color(0xFFDC2626),
            foregroundColor: Colors.white,
            title: Text(
              isBn ? 'দুর্যোগ সতর্কতা' : 'Disaster Alerts',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ),
          floatingActionButton: _canManage
              ? FloatingActionButton.extended(
                  backgroundColor: const Color(0xFFDC2626),
                  foregroundColor: Colors.white,
                  onPressed: () => _openAlertForm(isBn: isBn),
                  icon: const Icon(Icons.add_alert_rounded),
                  label: Text(isBn ? 'নতুন সতর্কতা' : 'New Alert'),
                )
              : null,
          body: Column(
            children: [
              Container(
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Row(
                  children: [
                    const Icon(Icons.location_on, color: Color(0xFFDC2626)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _selectedZilla,
                        decoration: InputDecoration(
                          labelText: isBn ? 'জেলা ফিল্টার' : 'District Filter',
                          isDense: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        items: zillaOptions
                            .map(
                              (z) => DropdownMenuItem<String>(
                                value: z,
                                child: Text(
                                  z == 'All'
                                      ? (isBn ? 'সকল জেলা' : 'All Districts')
                                      : z,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) _updateZillaFilter(val);
                        },
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: StreamBuilder<AlertSnapshot>(
                  stream: _alertsStream,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            isBn
                                ? 'সতর্কবার্তা লোড করা যায়নি।'
                                : 'Failed to load alerts.',
                            style: TextStyle(color: Colors.red.shade700),
                          ),
                        ),
                      );
                    }
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final docs = [...(snapshot.data?.docs ?? [])];
                    docs.sort((a, b) {
                      final da =
                          _parseDate(
                            a.data()['createdAt'],
                          )?.millisecondsSinceEpoch ??
                          0;
                      final db =
                          _parseDate(
                            b.data()['createdAt'],
                          )?.millisecondsSinceEpoch ??
                          0;
                      return db.compareTo(da);
                    });

                    if (docs.isEmpty) {
                      return Center(
                        child: Text(
                          isBn
                              ? 'এই এলাকায় কোনো সতর্কবার্তা নেই।'
                              : 'No disaster alerts for this area.',
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        final doc = docs[index];
                        final d = doc.data();
                        final title =
                            (isBn
                                    ? (d['titleBn'] ??
                                          d['title'] ??
                                          'জরুরি সতর্কতা')
                                    : (d['titleEn'] ??
                                          d['title'] ??
                                          'Emergency Alert'))
                                .toString();
                        final desc =
                            (isBn
                                    ? (d['descriptionBn'] ??
                                          d['description'] ??
                                          d['details'] ??
                                          '')
                                    : (d['descriptionEn'] ??
                                          d['description'] ??
                                          d['details'] ??
                                          ''))
                                .toString();
                        final severity = (d['severity'] ?? 'High').toString();
                        final zilla = (d['zilla'] ?? 'All').toString();
                        final upazila = (d['upazila'] ?? 'All').toString();
                        final areaLabel = zilla == 'All'
                            ? (isBn ? 'সকল জেলা' : 'All Districts')
                            : (upazila == 'All' || upazila.isEmpty
                                  ? zilla
                                  : '$upazila, $zilla');
                        final date = _parseDate(d['createdAt']);
                        final sevColor = _severityColor(severity);

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: sevColor.withValues(alpha: 0.28),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: sevColor.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      severity,
                                      style: TextStyle(
                                        color: sevColor,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      areaLabel,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.grey.shade700,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  if (_canManage) ...[
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      icon: const Icon(
                                        Icons.edit,
                                        color: Colors.blue,
                                        size: 20,
                                      ),
                                      onPressed: () => _openAlertForm(
                                        isBn: isBn,
                                        docId: doc.id,
                                        existing: d,
                                      ),
                                    ),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      icon: const Icon(
                                        Icons.delete,
                                        color: Colors.red,
                                        size: 20,
                                      ),
                                      onPressed: () =>
                                          _deleteAlert(doc.id, isBn),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                title,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              if (desc.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  desc,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    height: 1.45,
                                  ),
                                ),
                              ],
                              if (date != null) ...[
                                const SizedBox(height: 8),
                                Text(
                                  '${date.day}/${date.month}/${date.year}',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: Colors.grey.shade500,
                                  ),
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

class _AlertFormDialog extends StatefulWidget {
  final bool isBn;
  final CollectionReference<AppMap> collection;
  final String defaultZilla;
  final String defaultUpazila;
  final String actorUid;
  final String? docId;
  final AppMap? existing;

  const _AlertFormDialog({
    required this.isBn,
    required this.collection,
    required this.defaultZilla,
    required this.defaultUpazila,
    required this.actorUid,
    this.docId,
    this.existing,
  });

  @override
  State<_AlertFormDialog> createState() => _AlertFormDialogState();
}

class _AlertFormDialogState extends State<_AlertFormDialog> {
  late final TextEditingController _titleBnCtrl;
  late final TextEditingController _titleEnCtrl;
  late final TextEditingController _descBnCtrl;
  late final TextEditingController _descEnCtrl;
  late final TextEditingController _upazilaCtrl;

  late String _targetScope; // 'all' | 'zilla' | 'upazila'
  late String _selectedZilla;
  late String _selectedSeverity;
  bool _isSaving = false;

  static const _severities = ['Low', 'Medium', 'High', 'Critical'];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    final zillas = BdLocations.zillas;

    _titleBnCtrl = TextEditingController(
      text: (e?['titleBn'] ?? e?['title'] ?? '').toString(),
    );
    _titleEnCtrl = TextEditingController(
      text: (e?['titleEn'] ?? e?['title'] ?? '').toString(),
    );
    _descBnCtrl = TextEditingController(
      text: (e?['descriptionBn'] ?? e?['description'] ?? '').toString(),
    );
    _descEnCtrl = TextEditingController(
      text: (e?['descriptionEn'] ?? e?['description'] ?? '').toString(),
    );

    final rawZilla = (e?['zilla'] ?? '').toString().trim();
    final rawUpazila = (e?['upazila'] ?? '').toString().trim();

    if (e != null) {
      _targetScope =
          (e['targetScope'] ??
                  (rawZilla == 'All'
                      ? 'all'
                      : (rawUpazila.isNotEmpty && rawUpazila != 'All'
                            ? 'upazila'
                            : 'zilla')))
              .toString();
      _selectedZilla = zillas.contains(rawZilla)
          ? rawZilla
          : (zillas.contains(widget.defaultZilla)
                ? widget.defaultZilla
                : zillas.first);
      _upazilaCtrl = TextEditingController(
        text: rawUpazila == 'All' ? '' : rawUpazila,
      );
    } else {
      _targetScope = 'zilla';
      _selectedZilla = zillas.contains(widget.defaultZilla)
          ? widget.defaultZilla
          : zillas.first;
      _upazilaCtrl = TextEditingController(
        text: widget.defaultUpazila == 'All' ? '' : widget.defaultUpazila,
      );
    }

    final rawSeverity = (e?['severity'] ?? 'High').toString();
    _selectedSeverity = _severities.contains(rawSeverity)
        ? rawSeverity
        : 'High';
  }

  @override
  void dispose() {
    _titleBnCtrl.dispose();
    _titleEnCtrl.dispose();
    _descBnCtrl.dispose();
    _descEnCtrl.dispose();
    _upazilaCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final isBn = widget.isBn;
    final titleBn = _titleBnCtrl.text.trim();
    final titleEn = _titleEnCtrl.text.trim();
    final descBn = _descBnCtrl.text.trim();
    final descEn = _descEnCtrl.text.trim();

    if ((titleBn.isEmpty && titleEn.isEmpty) ||
        (descBn.isEmpty && descEn.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isBn
                ? 'শিরোনাম ও বিবরণ আবশ্যক!'
                : 'Title and description are required!',
          ),
        ),
      );
      return;
    }

    final upazilaInput = _upazilaCtrl.text.trim();
    if (_targetScope == 'upazila' && upazilaInput.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isBn ? 'উপজেলার নাম লিখুন!' : 'Please enter an upazila name!',
          ),
        ),
      );
      return;
    }

    final zillaValue = _targetScope == 'all' ? 'All' : _selectedZilla;
    final upazilaValue = _targetScope == 'upazila' ? upazilaInput : 'All';

    setState(() => _isSaving = true);

    final payload = <String, dynamic>{
      'titleBn': titleBn.isNotEmpty ? titleBn : titleEn,
      'titleEn': titleEn.isNotEmpty ? titleEn : titleBn,
      'descriptionBn': descBn.isNotEmpty ? descBn : descEn,
      'descriptionEn': descEn.isNotEmpty ? descEn : descBn,
      'severity': _selectedSeverity,
      'targetScope': _targetScope,
      'zilla': zillaValue,
      'upazila': upazilaValue,
      'updatedAt': FieldValue.serverTimestamp(),
      'updatedBy': widget.actorUid,
    };

    try {
      if (widget.docId == null) {
        payload['createdAt'] = FieldValue.serverTimestamp();
        payload['createdBy'] = widget.actorUid;
        await widget.collection.add(payload);
      } else {
        await widget.collection.doc(widget.docId).update(payload);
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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Text(
        widget.docId == null
            ? (isBn ? 'নতুন দুর্যোগ সতর্কতা' : 'Publish Disaster Alert')
            : (isBn ? 'সতর্কতা এডিট করুন' : 'Edit Disaster Alert'),
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _targetScope,
                decoration: InputDecoration(
                  labelText: isBn ? 'টার্গেট এলাকা' : 'Target Scope',
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
                items: [
                  DropdownMenuItem(
                    value: 'all',
                    child: Text(isBn ? 'সকল জেলা (All)' : 'All Districts'),
                  ),
                  DropdownMenuItem(
                    value: 'zilla',
                    child: Text(isBn ? 'নির্দিষ্ট জেলা' : 'Specific District'),
                  ),
                  DropdownMenuItem(
                    value: 'upazila',
                    child: Text(isBn ? 'নির্দিষ্ট উপজেলা' : 'Specific Upazila'),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _targetScope = v);
                },
              ),
              if (_targetScope != 'all') ...[
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _selectedZilla,
                  decoration: InputDecoration(
                    labelText: isBn ? 'জেলা *' : 'District (Zilla) *',
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: BdLocations.zillas
                      .map(
                        (z) =>
                            DropdownMenuItem<String>(value: z, child: Text(z)),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedZilla = v);
                  },
                ),
              ],
              if (_targetScope == 'upazila') ...[
                const SizedBox(height: 10),
                TextField(
                  controller: _upazilaCtrl,
                  decoration: InputDecoration(
                    labelText: isBn ? 'উপজেলা *' : 'Upazila *',
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _selectedSeverity,
                decoration: InputDecoration(
                  labelText: isBn ? 'তীব্রতা' : 'Severity',
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
                items: _severities
                    .map(
                      (s) => DropdownMenuItem<String>(value: s, child: Text(s)),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _selectedSeverity = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _titleBnCtrl,
                decoration: InputDecoration(
                  labelText: isBn ? 'শিরোনাম (বাংলা) *' : 'Title (Bangla) *',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _titleEnCtrl,
                decoration: InputDecoration(
                  labelText: isBn ? 'শিরোনাম (ইংরেজি)' : 'Title (English)',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _descBnCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: isBn
                      ? 'বিস্তারিত (বাংলা) *'
                      : 'Details (Bangla) *',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _descEnCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: isBn ? 'বিস্তারিত (ইংরেজি)' : 'Details (English)',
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
            backgroundColor: const Color(0xFFDC2626),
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
              : Text(isBn ? 'প্রকাশ করুন' : 'Publish'),
        ),
      ],
    );
  }
}
