import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../authentication/models/user_model.dart';

typedef ControlDocMap = Map<String, dynamic>;
typedef ControlQuerySnap = QuerySnapshot<ControlDocMap>;

class SuperAdminUserControlScreen extends StatefulWidget {
  final UserModel currentUser;
  final bool hasDelegatedAccess;

  const SuperAdminUserControlScreen({
    super.key,
    required this.currentUser,
    this.hasDelegatedAccess = false,
  });

  @override
  State<SuperAdminUserControlScreen> createState() =>
      _SuperAdminUserControlScreenState();
}

class _SuperAdminUserControlScreenState
    extends State<SuperAdminUserControlScreen>
    with SingleTickerProviderStateMixin {
  static const Color _headerNavy = Color(0xFF0F172A);
  static const Color _accentTeal = Color(0xFF0D9488);
  static const Color _accentAmber = Color(0xFFF59E0B);
  static const Color _pageBg = Color(0xFFF8FAFC);

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  late final TabController _tabController;
  final TextEditingController _searchController = TextEditingController();

  final TextEditingController _newsTitleCtrl = TextEditingController();
  final TextEditingController _newsBodyCtrl = TextEditingController();
  String _newsTargetZilla = 'All';
  DateTime _newsDeadline = DateTime.now().add(const Duration(days: 7));
  bool _isPublishingNews = false;
  bool _isClearingNews = false;

  late final Stream<ControlQuerySnap> _usersStream;
  late final Stream<ControlQuerySnap> _logsStream;
  late final Stream<ControlQuerySnap> _ipRulesStream;
  late final Stream<ControlQuerySnap> _subAdminsStream;
  late final Stream<ControlQuerySnap> _permissionsStream;
  late final Stream<ControlQuerySnap> _recruitmentNewsStream;

  String _searchQuery = '';
  String _logFilter = 'ALL';
  bool _isClearingLogs = false;
  String? _currentDeviceIp;

  bool get _isSuperAdmin => widget.currentUser.isSuperAdmin;
  bool get _canManage => _isSuperAdmin || widget.hasDelegatedAccess;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);

    _usersStream = _firestore.collection('users').snapshots();
    _logsStream = _firestore
        .collection('user_activity_logs')
        .orderBy('timestamp', descending: true)
        .limit(200)
        .snapshots();
    _ipRulesStream = _firestore.collection('ip_access_rules').snapshots();
    _subAdminsStream = _firestore
        .collection('users')
        .where('isAdmin', isEqualTo: true)
        .snapshots();
    _permissionsStream = _firestore.collection('admin_permissions').snapshots();
    _recruitmentNewsStream = _firestore
        .collection('sub_admin_recruitment_news')
        .orderBy('createdAt', descending: true)
        .limit(40)
        .snapshots();

    _fetchCurrentIp();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _newsTitleCtrl.dispose();
    _newsBodyCtrl.dispose();
    super.dispose();
  }

  String _formatTimestamp(dynamic raw) {
    final dt = raw is Timestamp
        ? raw.toDate()
        : DateTime.tryParse((raw ?? '').toString().trim());
    if (dt == null) {
      final str = (raw ?? '').toString().trim();
      return str.isEmpty ? '-' : str;
    }
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final local = dt.toLocal();
    final h24 = local.hour;
    final period = h24 >= 12 ? 'PM' : 'AM';
    final h12 = h24 == 0 ? 12 : (h24 > 12 ? h24 - 12 : h24);
    final min = local.minute.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    return '$day ${months[local.month - 1]} ${local.year}, $h12:$min $period';
  }

  bool _isNewsExpired(ControlDocMap d) {
    final raw = d['deadlineAt'];
    if (raw is Timestamp) return raw.toDate().isBefore(DateTime.now());
    return false;
  }

  Future<void> _fetchCurrentIp() async {
    try {
      final res = await http
          .get(Uri.parse('https://api.ipify.org?format=json'))
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 200 && mounted) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map) {
          setState(() => _currentDeviceIp = decoded['ip']?.toString());
        }
      }
    } catch (_) {}
  }

  Future<void> _logControlAction({
    required String actionType,
    required String summary,
    String? targetUid,
    String? targetName,
  }) async {
    try {
      await _firestore.collection('user_activity_logs').add({
        'actorUid': widget.currentUser.uid,
        'actorName': widget.currentUser.name,
        'actorRole': _isSuperAdmin ? 'SuperAdmin' : 'PermittedSubAdmin',
        'category': 'ADMIN_CONTROL',
        'actionType': actionType,
        'summary': summary,
        'targetUid': targetUid ?? '',
        'targetName': targetName ?? '',
        'ipAddress': _currentDeviceIp ?? 'unknown',
        'timestamp': DateTime.now().toIso8601String(),
      });
    } catch (_) {}
  }

  Future<void> _pickNewsDeadline() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _newsDeadline.isBefore(now) ? now : _newsDeadline,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_newsDeadline),
    );
    if (!mounted) return;
    setState(() {
      _newsDeadline = DateTime(
        date.year,
        date.month,
        date.day,
        time?.hour ?? 23,
        time?.minute ?? 59,
      );
    });
  }

  Future<void> _publishRecruitmentNews() async {
    if (!_isSuperAdmin || _isPublishingNews) return;
    final title = _newsTitleCtrl.text.trim();
    final body = _newsBodyCtrl.text.trim();

    if (title.isEmpty || body.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('নিয়োগের শিরোনাম ও বার্তা লিখুন')),
      );
      return;
    }

    setState(() => _isPublishingNews = true);
    try {
      await _firestore.collection('sub_admin_recruitment_news').add({
        'title': title,
        'message': body,
        'targetZilla': _newsTargetZilla,
        'deadlineAt': Timestamp.fromDate(_newsDeadline),
        'publishedByUid': widget.currentUser.uid,
        'publishedByName': widget.currentUser.name,
        'active': true,
        'createdAt': FieldValue.serverTimestamp(),
        'createdAtIso': DateTime.now().toIso8601String(),
      });

      await _logControlAction(
        actionType: 'PUBLISH_SUBADMIN_RECRUITMENT_NEWS',
        summary:
            'Sub-Admin নিয়োগ বিজ্ঞপ্তি প্রকাশ করা হয়েছে: "$title" ($_newsTargetZilla)',
      );

      _newsTitleCtrl.clear();
      _newsBodyCtrl.clear();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('সকল ইউজারের কাছে নিয়োগ নিউজ প্রকাশ করা হয়েছে'),
          backgroundColor: _accentTeal,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('প্রকাশ করতে সমস্যা হয়েছে: $e'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) setState(() => _isPublishingNews = false);
    }
  }

  Future<void> _deleteRecruitmentNews(String docId) async {
    if (!_isSuperAdmin) return;
    await _firestore
        .collection('sub_admin_recruitment_news')
        .doc(docId)
        .delete();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('নিয়োগ নিউজ মুছে ফেলা হয়েছে')),
    );
  }

  Future<void> _clearAllRecruitmentNews(
    List<QueryDocumentSnapshot<ControlDocMap>> docs,
  ) async {
    if (!_isSuperAdmin || _isClearingNews || docs.isEmpty) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('সব নিয়োগ নিউজ ক্লিয়ার করুন'),
        content: Text(
          '${docs.length}টি নিয়োগ নিউজ স্থায়ীভাবে মুছে ফেলতে চান?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('বাতিল'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('সব ক্লিয়ার করুন'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _isClearingNews = true);
    try {
      const int chunk = 450;
      for (var i = 0; i < docs.length; i += chunk) {
        final batch = _firestore.batch();
        final end = i + chunk < docs.length ? i + chunk : docs.length;
        for (var j = i; j < end; j++) {
          batch.delete(docs[j].reference);
        }
        await batch.commit();
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${docs.length}টি নিয়োগ নিউজ ক্লিয়ার হয়েছে')),
      );
    } finally {
      if (mounted) setState(() => _isClearingNews = false);
    }
  }

  Future<void> _deleteSingleActivityLog(String docId, String summary) async {
    if (!_canManage) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('লগ ডিলিট করুন'),
        content: Text('এই লগটি মুছে ফেলতে চান?\n\n"$summary"'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('বাতিল'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('ডিলিট'),
          ),
        ],
      ),
    );

    if (confirm != true) return;
    await _firestore.collection('user_activity_logs').doc(docId).delete();
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('লগটি মুছে ফেলা হয়েছে')));
  }

  Future<void> _clearAllActivityLogs() async {
    if (!_canManage || _isClearingLogs) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('সব লগ ক্লিয়ার করুন'),
        content: const Text(
          'Updates & Removals-এর সকল লগ স্থায়ীভাবে মুছে ফেলতে চান? এটি আর ফিরিয়ে আনা যাবে না।',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('বাতিল'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('সব ক্লিয়ার করুন'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isClearingLogs = true);
    try {
      final snap = await _firestore.collection('user_activity_logs').get();
      if (snap.docs.isEmpty) {
        if (mounted) setState(() => _isClearingLogs = false);
        return;
      }

      const int chunkSize = 450;
      for (var i = 0; i < snap.docs.length; i += chunkSize) {
        final batch = _firestore.batch();
        final end = (i + chunkSize < snap.docs.length)
            ? i + chunkSize
            : snap.docs.length;
        for (var j = i; j < end; j++) {
          batch.delete(snap.docs[j].reference);
        }
        await batch.commit();
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${snap.docs.length}টি লগ সফলভাবে ক্লিয়ার করা হয়েছে'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('ক্লিয়ার করতে সমস্যা হয়েছে: $e'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) setState(() => _isClearingLogs = false);
    }
  }

  Future<String> _resolveUserIp(ControlDocMap userData, String uid) async {
    final directIp = (userData['lastIp'] ?? userData['ipAddress'] ?? '')
        .toString()
        .trim();
    if (directIp.isNotEmpty && directIp.toLowerCase() != 'unknown') {
      return directIp;
    }

    try {
      final snap = await _firestore
          .collection('user_activity_logs')
          .where('actorUid', isEqualTo: uid)
          .limit(20)
          .get();

      String latestIp = '';
      String latestTime = '';
      for (final doc in snap.docs) {
        final d = doc.data();
        final ip = (d['ipAddress'] ?? '').toString().trim();
        final ts = (d['timestamp'] ?? '').toString();
        if (ip.isNotEmpty &&
            ip.toLowerCase() != 'unknown' &&
            ts.compareTo(latestTime) >= 0) {
          latestTime = ts;
          latestIp = ip;
        }
      }
      if (latestIp.isNotEmpty) return latestIp;
    } catch (_) {}

    return _currentDeviceIp ?? 'Not recorded yet';
  }

  Future<void> _setUserIpRule({
    required ControlDocMap userData,
    required String uid,
    required String ruleType,
  }) async {
    if (!_canManage) return;
    final userName = (userData['name'] ?? 'Unknown').toString();
    final initialIp = await _resolveUserIp(userData, uid);
    if (!mounted) return;

    final ipCtrl = TextEditingController(
      text: initialIp == 'Not recorded yet' ? '' : initialIp,
    );
    final noteCtrl = TextEditingController(
      text: ruleType == 'blacklist'
          ? 'Blocked from user list ($userName)'
          : 'Whitelisted from user list ($userName)',
    );

    try {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(
            ruleType == 'blacklist'
                ? 'ইউজার IP Blacklist করুন'
                : 'ইউজার IP Whitelist করুন',
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('ইউজার: $userName ($uid)'),
              const SizedBox(height: 10),
              TextField(
                controller: ipCtrl,
                decoration: const InputDecoration(
                  labelText: 'IP Address',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(
                  labelText: 'নোট / কারণ',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('বাতিল'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: ruleType == 'blacklist'
                    ? Colors.red.shade700
                    : _accentTeal,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(
                ruleType == 'blacklist' ? 'Blacklist করুন' : 'Whitelist করুন',
              ),
            ),
          ],
        ),
      );

      if (ok != true) return;
      final ip = ipCtrl.text.trim();
      if (ip.isEmpty) return;

      await _firestore.collection('ip_access_rules').add({
        'ip': ip,
        'type': ruleType,
        'active': true,
        'targetUid': uid,
        'targetName': userName,
        'note': noteCtrl.text.trim(),
        'createdBy': widget.currentUser.uid,
        'createdAt': DateTime.now().toIso8601String(),
      });

      await _logControlAction(
        actionType: ruleType == 'blacklist'
            ? 'USER_IP_BLACKLISTED'
            : 'USER_IP_WHITELISTED',
        summary: '$userName-এর IP ($ip) $ruleType-এ যুক্ত করা হয়েছে',
        targetUid: uid,
        targetName: userName,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '$ip সফলভাবে ${ruleType == 'blacklist' ? 'Blacklist' : 'Whitelist'} করা হয়েছে',
          ),
        ),
      );
    } finally {
      ipCtrl.dispose();
      noteCtrl.dispose();
    }
  }

  Future<void> _resetFailedAttempts(ControlDocMap data, String uid) async {
    if (!_canManage) return;
    final String userName = (data['name'] ?? 'Unknown').toString();

    await _firestore.collection('users').doc(uid).update({
      'failedLoginAttempts': 0,
      'cooldownUntil': FieldValue.delete(),
    });

    await _logControlAction(
      actionType: 'RESET_FAILED_ATTEMPTS',
      summary: '$userName ($uid)-এর ব্যর্থ লগইন চেষ্টা রিসেট করা হয়েছে',
      targetUid: uid,
      targetName: userName,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$userName-এর ব্যর্থ চেষ্টা রিসেট করা হয়েছে')),
    );
  }

  Future<void> _toggleBlockUser(ControlDocMap data, String uid) async {
    if (!_canManage) return;
    final bool currentlyBlocked = data['isBlocked'] == true;
    final String userName = (data['name'] ?? 'Unknown').toString();

    if (currentlyBlocked) {
      await _firestore.collection('users').doc(uid).update({
        'isBlocked': false,
        'failedLoginAttempts': 0,
        'cooldownUntil': FieldValue.delete(),
        'blockedReason': FieldValue.delete(),
        'blockedAt': FieldValue.delete(),
      });
      await _logControlAction(
        actionType: 'UNBLOCK_USER',
        summary: '$userName ($uid) অ্যাকাউন্ট আনব্লক করা হয়েছে',
        targetUid: uid,
        targetName: userName,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$userName-এর অ্যাকাউন্ট আনব্লক করা হয়েছে')),
      );
      return;
    }

    final reasonCtrl = TextEditingController(
      text: 'সন্দেহজনক কার্যকলাপ / থ্রেট শনাক্ত',
    );
    try {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('থ্রেট অ্যাকাউন্ট ব্লক করুন'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('ইউজার: $userName ($uid)'),
              const SizedBox(height: 10),
              TextField(
                controller: reasonCtrl,
                decoration: const InputDecoration(
                  labelText: 'ব্লক করার কারণ',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('বাতিল'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade700,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text(
                'ব্লক করুন',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      );

      if (confirm != true) return;
      final reason = reasonCtrl.text.trim().isEmpty
          ? 'Security Threat Detected'
          : reasonCtrl.text.trim();

      await _firestore.collection('users').doc(uid).update({
        'isBlocked': true,
        'blockedReason': reason,
        'blockedAt': DateTime.now().toIso8601String(),
      });

      await _logControlAction(
        actionType: 'BLOCK_THREAT_USER',
        summary: '$userName ($uid) ব্লক করা হয়েছে — কারণ: $reason',
        targetUid: uid,
        targetName: userName,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$userName-এর অ্যাকাউন্ট ব্লক করা হয়েছে')),
      );
    } finally {
      reasonCtrl.dispose();
    }
  }

  Future<void> _editUserInfo(ControlDocMap data, String uid) async {
    if (!_canManage) return;
    final nameCtrl = TextEditingController(
      text: (data['name'] ?? '').toString(),
    );
    final zillaCtrl = TextEditingController(
      text: (data['zilla'] ?? '').toString(),
    );
    final upazilaCtrl = TextEditingController(
      text: (data['upazila'] ?? '').toString(),
    );
    final unionCtrl = TextEditingController(
      text: (data['union'] ?? '').toString(),
    );
    final landCtrl = TextEditingController(
      text: (data['totalLandDecimal'] ?? 0).toString(),
    );
    String selectedRole = (data['role'] ?? 'Farmer').toString();
    bool isAdminFlag = data['isAdmin'] == true;

    try {
      final saved = await showDialog<bool>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setLocal) => AlertDialog(
            title: Text('ইউজার তথ্য নিয়ন্ত্রণ: ${data['name'] ?? ''}'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'নাম'),
                  ),
                  TextField(
                    controller: zillaCtrl,
                    decoration: const InputDecoration(labelText: 'জেলা'),
                  ),
                  TextField(
                    controller: upazilaCtrl,
                    decoration: const InputDecoration(labelText: 'উপজেলা'),
                  ),
                  TextField(
                    controller: unionCtrl,
                    decoration: const InputDecoration(labelText: 'ইউনিয়ন'),
                  ),
                  TextField(
                    controller: landCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'মোট জমি (শতাংশ)',
                    ),
                  ),
                  if (_isSuperAdmin) ...[
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: selectedRole == 'Admin'
                          ? 'Admin'
                          : 'Farmer',
                      decoration: const InputDecoration(labelText: 'Role'),
                      items: const [
                        DropdownMenuItem(
                          value: 'Farmer',
                          child: Text('Farmer'),
                        ),
                        DropdownMenuItem(value: 'Admin', child: Text('Admin')),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setLocal(() {
                            selectedRole = val;
                            isAdminFlag = val == 'Admin';
                          });
                        }
                      },
                    ),
                    SwitchListTile(
                      title: const Text('Sub-Admin Status'),
                      value: isAdminFlag,
                      onChanged: (v) => setLocal(() {
                        isAdminFlag = v;
                        selectedRole = v ? 'Admin' : 'Farmer';
                      }),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('বাতিল'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('সেভ করুন'),
              ),
            ],
          ),
        ),
      );

      if (saved != true) return;

      final double landVal = double.tryParse(landCtrl.text.trim()) ?? 0;
      final ControlDocMap updatePayload = {
        'name': nameCtrl.text.trim(),
        'zilla': zillaCtrl.text.trim(),
        'upazila': upazilaCtrl.text.trim(),
        'union': unionCtrl.text.trim(),
        'totalLandDecimal': landVal,
      };
      if (_isSuperAdmin && data['isSuperAdmin'] != true) {
        updatePayload['role'] = selectedRole;
        updatePayload['isAdmin'] = isAdminFlag;
      }

      await _firestore.collection('users').doc(uid).update(updatePayload);
      await _logControlAction(
        actionType: 'ADMIN_UPDATED_USER',
        summary:
            '${nameCtrl.text.trim()} ($uid) এর প্রোফাইল তথ্য আপডেট করা হয়েছে',
        targetUid: uid,
        targetName: nameCtrl.text.trim(),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('ইউজার তথ্য আপডেট হয়েছে')));
    } finally {
      nameCtrl.dispose();
      zillaCtrl.dispose();
      upazilaCtrl.dispose();
      unionCtrl.dispose();
      landCtrl.dispose();
    }
  }

  Future<void> _deleteUserDoc(ControlDocMap data, String uid) async {
    if (!_canManage || data['isSuperAdmin'] == true) return;
    final String userName = (data['name'] ?? 'Unknown').toString();

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ইউজার রিমুভ নিশ্চিত করুন'),
        content: Text(
          '$userName ($uid)-এর ডাটাবেস রেকর্ড স্থায়ীভাবে ডিলিট করতে চান?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('বাতিল'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'ডিলিট করুন',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    await _firestore.collection('users').doc(uid).delete();
    await _logControlAction(
      actionType: 'ADMIN_REMOVED_USER',
      summary: '$userName ($uid) ডাটাবেস থেকে রিমুভ করা হয়েছে',
      targetUid: uid,
      targetName: userName,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$userName রিমুভ করা হয়েছে')));
  }

  Future<void> _addIpRuleDialog() async {
    if (!_canManage) return;
    final ipCtrl = TextEditingController(text: _currentDeviceIp ?? '');
    final noteCtrl = TextEditingController();
    String listType = 'blacklist';

    try {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setLocal) => AlertDialog(
            title: const Text('IP Whitelist / Blacklist যুক্ত করুন'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: listType,
                  decoration: const InputDecoration(labelText: 'লিস্টের ধরন'),
                  items: const [
                    DropdownMenuItem(
                      value: 'blacklist',
                      child: Text('Blacklist (ব্লকড IP)'),
                    ),
                    DropdownMenuItem(
                      value: 'whitelist',
                      child: Text('Whitelist (অনুমোদিত IP)'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setLocal(() => listType = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: ipCtrl,
                  decoration: const InputDecoration(
                    labelText: 'IP Address (যেমন: 103.xxx.xxx.xxx)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'নোট / কারণ (ঐচ্ছিক)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('বাতিল'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('যুক্ত করুন'),
              ),
            ],
          ),
        ),
      );

      if (ok != true) return;
      final ip = ipCtrl.text.trim();
      if (ip.isEmpty) return;

      await _firestore.collection('ip_access_rules').add({
        'ip': ip,
        'type': listType,
        'active': true,
        'note': noteCtrl.text.trim(),
        'createdBy': widget.currentUser.uid,
        'createdAt': DateTime.now().toIso8601String(),
      });

      await _logControlAction(
        actionType: 'IP_RULE_ADDED',
        summary: 'IP $ip কে $listType-এ যুক্ত করা হয়েছে',
      );
    } finally {
      ipCtrl.dispose();
      noteCtrl.dispose();
    }
  }

  Future<void> _toggleSubAdminPermission(
    String subAdminUid,
    String subAdminName,
    bool grant,
  ) async {
    if (!_isSuperAdmin) return;
    await _firestore.collection('admin_permissions').doc(subAdminUid).set({
      'uid': subAdminUid,
      'name': subAdminName,
      'canManageUsers': grant,
      'grantedBy': widget.currentUser.uid,
      'updatedAt': DateTime.now().toIso8601String(),
    }, SetOptions(merge: true));

    await _logControlAction(
      actionType: grant
          ? 'GRANT_SUBADMIN_DB_ACCESS'
          : 'REVOKE_SUBADMIN_DB_ACCESS',
      summary: grant
          ? '$subAdminName ($subAdminUid)-কে User Database Control অনুমতি দেওয়া হয়েছে'
          : '$subAdminName ($subAdminUid)-এর User Database Control অনুমতি বাতিল করা হয়েছে',
      targetUid: subAdminUid,
      targetName: subAdminName,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_canManage) {
      return Scaffold(
        backgroundColor: _pageBg,
        appBar: AppBar(
          backgroundColor: _headerNavy,
          foregroundColor: Colors.white,
          title: const Text('User Database Control'),
        ),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'এই প্যানেলটি শুধুমাত্র Super Admin অথবা অনুমতিপ্রাপ্ত Sub-Admin ব্যবহার করতে পারবেন।',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: _pageBg,
      appBar: AppBar(
        backgroundColor: _headerNavy,
        foregroundColor: Colors.white,
        elevation: 2,
        title: const Text(
          'Super Admin — User DB & Threat Control',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: _accentAmber,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(icon: Icon(Icons.people_alt), text: 'Users & Threats'),
            Tab(icon: Icon(Icons.history), text: 'Updates & Removals'),
            Tab(icon: Icon(Icons.security), text: 'IP Whitelist/Blacklist'),
            Tab(
              icon: Icon(Icons.admin_panel_settings),
              text: 'Super Admin Access',
            ),
            Tab(
              icon: Icon(Icons.campaign_rounded),
              text: 'Sub-Admin Recruitment',
            ),
          ],
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildUsersTab(),
              _buildActivityLogsTab(),
              _buildIpRulesTab(),
              _buildSubAdminPermissionsTab(),
              _buildSubAdminRecruitmentTab(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSubAdminRecruitmentTab() {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        if (_isSuperAdmin)
          Card(
            color: Colors.white,
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.campaign_rounded, color: _accentTeal),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Sub-Admin নিয়োগ নিউজ Inbox (সব ইউজারের জন্য)',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: _headerNavy,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _newsTitleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'নিউজের শিরোনাম',
                      hintText: 'যেমন: নতুন সাব-অ্যাডমিন নিয়োগ চলছে',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _newsBodyCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'বিস্তারিত বার্তা / যোগ্যতা',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: _newsTargetZilla,
                    decoration: const InputDecoration(
                      labelText: 'লক্ষ্য এলাকা',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'All',
                        child: Text('সকল জেলা (All Users)'),
                      ),
                      DropdownMenuItem(value: 'Dhaka', child: Text('Dhaka')),
                      DropdownMenuItem(
                        value: 'Mymensingh',
                        child: Text('Mymensingh'),
                      ),
                      DropdownMenuItem(
                        value: 'Kishoreganj',
                        child: Text('Kishoreganj'),
                      ),
                      DropdownMenuItem(value: 'Sylhet', child: Text('Sylhet')),
                      DropdownMenuItem(
                        value: 'Chattogram',
                        child: Text('Chattogram'),
                      ),
                      DropdownMenuItem(
                        value: 'Rajshahi',
                        child: Text('Rajshahi'),
                      ),
                      DropdownMenuItem(value: 'Khulna', child: Text('Khulna')),
                      DropdownMenuItem(
                        value: 'Rangpur',
                        child: Text('Rangpur'),
                      ),
                      DropdownMenuItem(
                        value: 'Barishal',
                        child: Text('Barishal'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _newsTargetZilla = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _pickNewsDeadline,
                    icon: const Icon(Icons.schedule),
                    label: Text('Deadline: ${_formatTimestamp(_newsDeadline)}'),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _accentTeal,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    onPressed: _isPublishingNews
                        ? null
                        : _publishRecruitmentNews,
                    icon: _isPublishingNews
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.send_rounded),
                    label: Text(
                      _isPublishingNews
                          ? 'প্রকাশ হচ্ছে...'
                          : 'Publish News to All Users',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 14),
        StreamBuilder<ControlQuerySnap>(
          stream: _recruitmentNewsStream,
          builder: (context, snap) {
            final docs = snap.data?.docs ?? [];
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'প্রকাশিত নিয়োগ নিউজসমূহ',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: _headerNavy,
                        ),
                      ),
                    ),
                    if (_isSuperAdmin)
                      TextButton.icon(
                        onPressed: (docs.isEmpty || _isClearingNews)
                            ? null
                            : () => _clearAllRecruitmentNews(docs),
                        icon: Icon(
                          Icons.delete_sweep,
                          color: Colors.red.shade700,
                        ),
                        label: Text(
                          _isClearingNews ? 'Clearing...' : 'Clear All',
                          style: TextStyle(color: Colors.red.shade700),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                if (docs.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(14),
                      child: Text('এখনো কোনো নিয়োগ নিউজ প্রকাশ করা হয়নি'),
                    ),
                  ),
                ...docs.map((doc) {
                  final d = doc.data();
                  final expired = _isNewsExpired(d);
                  return Card(
                    color: Colors.white,
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: expired
                            ? Colors.red.shade50
                            : const Color(0xFFE6F4F1),
                        child: Icon(
                          expired
                              ? Icons.timer_off
                              : Icons.notifications_active,
                          color: expired ? Colors.red.shade700 : _accentTeal,
                        ),
                      ),
                      title: Text(
                        '${d['title'] ?? ''}${expired ? ' (Expired)' : ''}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        '${d['message'] ?? ''}\nArea: ${d['targetZilla'] ?? 'All'} • Deadline: ${_formatTimestamp(d['deadlineAt'])}',
                      ),
                      isThreeLine: true,
                      trailing: _isSuperAdmin
                          ? IconButton(
                              icon: Icon(
                                Icons.delete,
                                color: Colors.red.shade700,
                              ),
                              onPressed: () => _deleteRecruitmentNews(doc.id),
                            )
                          : null,
                    ),
                  );
                }),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildUsersTab() {
    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.all(12),
          child: TextField(
            controller: _searchController,
            onChanged: (v) =>
                setState(() => _searchQuery = v.trim().toLowerCase()),
            decoration: InputDecoration(
              hintText: 'নাম, মোবাইল নম্বর, ইমেইল বা UID দিয়ে খুঁজুন...',
              prefixIcon: const Icon(Icons.search, color: _headerNavy),
              filled: true,
              fillColor: _pageBg,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.blueGrey.shade300),
              ),
            ),
          ),
        ),
        Expanded(
          child: StreamBuilder<ControlQuerySnap>(
            stream: _usersStream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final docs = (snapshot.data?.docs ?? []).where((doc) {
                if (_searchQuery.isEmpty) return true;
                final d = doc.data();
                final blob =
                    '${d['name'] ?? ''} ${d['phone'] ?? ''} ${d['email'] ?? ''} ${doc.id}'
                        .toLowerCase();
                return blob.contains(_searchQuery);
              }).toList();

              if (docs.isEmpty) {
                return const Center(child: Text('কোনো ইউজার পাওয়া যায়নি'));
              }

              return StreamBuilder<ControlQuerySnap>(
                stream: _logsStream,
                builder: (context, logsSnap) {
                  final Map<String, String> latestIpByUid = {};
                  for (final logDoc in logsSnap.data?.docs ?? []) {
                    final ld = logDoc.data();
                    final actorUid = (ld['actorUid'] ?? '').toString();
                    final ip = (ld['ipAddress'] ?? '').toString().trim();
                    if (actorUid.isNotEmpty &&
                        ip.isNotEmpty &&
                        ip.toLowerCase() != 'unknown' &&
                        !latestIpByUid.containsKey(actorUid)) {
                      latestIpByUid[actorUid] = ip;
                    }
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: docs.length,
                    itemBuilder: (context, index) {
                      final d = docs[index].data();
                      final uid = docs[index].id;
                      final isBlocked = d['isBlocked'] == true;
                      final isSuper = d['isSuperAdmin'] == true;
                      final directIp = (d['lastIp'] ?? d['ipAddress'] ?? '')
                          .toString()
                          .trim();
                      final displayIp =
                          (directIp.isNotEmpty &&
                              directIp.toLowerCase() != 'unknown')
                          ? directIp
                          : (latestIpByUid[uid] ?? (_currentDeviceIp ?? 'N/A'));
                      final failedAttempts = (d['failedLoginAttempts'] ?? 0)
                          .toString();
                      final rawDevice = (d['lastDevice'] ?? '')
                          .toString()
                          .trim();
                      final lastDevice =
                          (rawDevice.isEmpty || rawDevice == 'Unknown Device')
                          ? 'রেকর্ড হয়নি (পুনরায় লগইন করুন)'
                          : rawDevice;

                      return Card(
                        color: Colors.white,
                        elevation: 1.5,
                        margin: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: isBlocked
                                ? Colors.red.shade50
                                : const Color(0xFFE6F4F1),
                            child: Icon(
                              isBlocked ? Icons.block : Icons.person,
                              color: isBlocked
                                  ? Colors.red.shade700
                                  : _accentTeal,
                            ),
                          ),
                          title: Text(
                            '${d['name'] ?? 'নাম নেই'} (${d['role'] ?? 'Farmer'})',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: _headerNavy,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'ফোন: ${d['phone'] ?? '-'} | জেলা: ${d['zilla'] ?? '-'}',
                              ),
                              Text(
                                'IP: $displayIp | ব্যর্থ চেষ্টা: $failedAttempts',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: _accentTeal,
                                ),
                              ),
                              Text(
                                'ডিভাইস: $lastDevice',
                                style: const TextStyle(fontSize: 12),
                              ),
                              Text(
                                'UID: $uid',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.black54,
                                ),
                              ),
                              if (isBlocked)
                                Text(
                                  'BLOCKED: ${d['blockedReason'] ?? 'Threat'}',
                                  style: TextStyle(
                                    color: Colors.red.shade700,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                            ],
                          ),
                          isThreeLine: true,
                          trailing: PopupMenuButton<String>(
                            icon: const Icon(
                              Icons.more_vert,
                              color: _headerNavy,
                            ),
                            onSelected: (value) {
                              switch (value) {
                                case 'edit':
                                  _editUserInfo(d, uid);
                                  break;
                                case 'whitelist_ip':
                                  _setUserIpRule(
                                    userData: d,
                                    uid: uid,
                                    ruleType: 'whitelist',
                                  );
                                  break;
                                case 'blacklist_ip':
                                  _setUserIpRule(
                                    userData: d,
                                    uid: uid,
                                    ruleType: 'blacklist',
                                  );
                                  break;
                                case 'reset_attempts':
                                  _resetFailedAttempts(d, uid);
                                  break;
                                case 'block':
                                  _toggleBlockUser(d, uid);
                                  break;
                                case 'delete':
                                  _deleteUserDoc(d, uid);
                                  break;
                              }
                            },
                            itemBuilder: (ctx) => [
                              const PopupMenuItem(
                                value: 'edit',
                                child: Text('তথ্য এডিট করুন'),
                              ),
                              const PopupMenuItem(
                                value: 'whitelist_ip',
                                child: Text('IP Whitelist করুন'),
                              ),
                              PopupMenuItem(
                                value: 'blacklist_ip',
                                child: Text(
                                  'IP Blacklist করুন',
                                  style: TextStyle(color: Colors.red.shade700),
                                ),
                              ),
                              const PopupMenuItem(
                                value: 'reset_attempts',
                                child: Text('ব্যর্থ চেষ্টা রিসেট করুন'),
                              ),
                              PopupMenuItem(
                                value: 'block',
                                child: Text(
                                  isBlocked
                                      ? 'অ্যাকাউন্ট আনব্লক করুন'
                                      : 'থ্রেট ব্লক করুন',
                                ),
                              ),
                              if (!isSuper)
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text(
                                    'ডাটাবেস থেকে রিমুভ করুন',
                                    style: TextStyle(
                                      color: Colors.red.shade700,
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
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildActivityLogsTab() {
    return StreamBuilder<ControlQuerySnap>(
      stream: _logsStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final allLogs = snapshot.data?.docs ?? [];
        final logs = allLogs.where((doc) {
          if (_logFilter == 'ALL') return true;
          return (doc.data()['category'] ?? '').toString() == _logFilter;
        }).toList();

        return Column(
          children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'মোট লগ: ${logs.length}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: _headerNavy,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.red.shade700,
                    ),
                    onPressed: (allLogs.isEmpty || _isClearingLogs)
                        ? null
                        : _clearAllActivityLogs,
                    icon: const Icon(Icons.delete_sweep, size: 20),
                    label: Text(_isClearingLogs ? 'Clearing...' : 'Clear All'),
                  ),
                ],
              ),
            ),
            Container(
              color: Colors.white,
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('All'),
                    selected: _logFilter == 'ALL',
                    onSelected: (_) => setState(() => _logFilter = 'ALL'),
                  ),
                  ChoiceChip(
                    label: const Text('User Activity'),
                    selected: _logFilter == 'USER_ACTIVITY',
                    onSelected: (_) =>
                        setState(() => _logFilter = 'USER_ACTIVITY'),
                  ),
                  ChoiceChip(
                    label: const Text('Admin Control'),
                    selected: _logFilter == 'ADMIN_CONTROL',
                    onSelected: (_) =>
                        setState(() => _logFilter = 'ADMIN_CONTROL'),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: logs.isEmpty
                  ? const Center(child: Text('এখনো কোনো আপডেট বা রিমুভ লগ নেই'))
                  : ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: logs.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, i) {
                        final doc = logs[i];
                        final l = doc.data();
                        final summary = (l['summary'] ?? l['actionType'] ?? '')
                            .toString();
                        final isAdminLog = l['category'] == 'ADMIN_CONTROL';
                        return Card(
                          color: Colors.white,
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: isAdminLog
                                  ? Colors.amber.shade50
                                  : const Color(0xFFE0F2FE),
                              child: Icon(
                                isAdminLog
                                    ? Icons.admin_panel_settings
                                    : Icons.track_changes,
                                color: isAdminLog
                                    ? Colors.amber.shade900
                                    : const Color(0xFF0284C7),
                              ),
                            ),
                            title: Text(
                              summary,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              'Actor: ${l['actorName'] ?? '-'} | IP: ${l['ipAddress'] ?? '-'}\n${_formatTimestamp(l['timestamp'])}',
                              style: const TextStyle(fontSize: 12),
                            ),
                            isThreeLine: true,
                            trailing: IconButton(
                              icon: Icon(
                                Icons.delete_outline,
                                color: Colors.red.shade700,
                              ),
                              onPressed: () =>
                                  _deleteSingleActivityLog(doc.id, summary),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildIpRulesTab() {
    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'বর্তমান IP: ${_currentDeviceIp ?? 'শনাক্ত হচ্ছে...'}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: _headerNavy,
                  ),
                ),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _accentTeal,
                  foregroundColor: Colors.white,
                ),
                onPressed: _addIpRuleDialog,
                icon: const Icon(Icons.add),
                label: const Text('IP Rule যুক্ত করুন'),
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<ControlQuerySnap>(
            stream: _ipRulesStream,
            builder: (context, snapshot) {
              final rules = snapshot.data?.docs ?? [];
              if (rules.isEmpty) {
                return const Center(
                  child: Text('কোনো IP Whitelist বা Blacklist সেট করা নেই'),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: rules.length,
                itemBuilder: (context, i) {
                  final r = rules[i].data();
                  final docId = rules[i].id;
                  final isBlack = r['type'] == 'blacklist';
                  return Card(
                    color: Colors.white,
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: Icon(
                        isBlack ? Icons.gpp_bad : Icons.verified_user,
                        color: isBlack ? Colors.red.shade700 : _accentTeal,
                      ),
                      title: Text(
                        '${r['ip']}  [${(r['type'] ?? '').toString().toUpperCase()}]',
                      ),
                      subtitle: Text(
                        'নোট: ${r['note'] ?? '-'} | Active: ${r['active'] == true ? 'Yes' : 'No'}',
                      ),
                      trailing: IconButton(
                        icon: Icon(Icons.delete, color: Colors.red.shade700),
                        onPressed: () async {
                          await _firestore
                              .collection('ip_access_rules')
                              .doc(docId)
                              .delete();
                          await _logControlAction(
                            actionType: 'IP_RULE_DELETED',
                            summary: 'IP ${r['ip']} রুল ডিলিট করা হয়েছে',
                          );
                        },
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSubAdminPermissionsTab() {
    if (!_isSuperAdmin) {
      return const Center(
        child: Text(
          'কেবল Super Admin অন্য Sub-Admin-কে অনুমতি দিতে বা বাতিল করতে পারবেন।',
        ),
      );
    }

    return StreamBuilder<ControlQuerySnap>(
      stream: _subAdminsStream,
      builder: (context, usersSnap) {
        if (usersSnap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final subAdmins = (usersSnap.data?.docs ?? [])
            .where((d) => d.data()['isSuperAdmin'] != true)
            .toList();

        if (subAdmins.isEmpty) {
          return const Center(child: Text('কোনো Sub-Admin পাওয়া যায়নি'));
        }

        return StreamBuilder<ControlQuerySnap>(
          stream: _permissionsStream,
          builder: (context, permSnap) {
            final permMap = <String, bool>{};
            for (final p in permSnap.data?.docs ?? []) {
              permMap[p.id] = p.data()['canManageUsers'] == true;
            }

            return ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: subAdmins.length,
              itemBuilder: (context, i) {
                final u = subAdmins[i].data();
                final uid = subAdmins[i].id;
                final name = (u['name'] ?? 'Sub-Admin').toString();
                final granted = permMap[uid] == true;

                return Card(
                  color: Colors.white,
                  margin: const EdgeInsets.only(bottom: 8),
                  child: SwitchListTile(
                    activeTrackColor: _accentTeal,
                    title: Text('$name (${u['phone'] ?? ''})'),
                    subtitle: Text('UID: $uid'),
                    value: granted,
                    onChanged: (val) =>
                        _toggleSubAdminPermission(uid, name, val),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}
