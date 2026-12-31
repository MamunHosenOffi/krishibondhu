import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_colors.dart';
import '../../features/admin_panel/views/admin_dashboard_screen.dart' as admin;
import '../../features/admin_panel/views/sub_admin_application_sheet.dart';
import '../../features/authentication/data/auth_repository.dart';
import '../../features/authentication/models/user_model.dart';
import '../../features/authentication/views/login_screen.dart';
import '../../features/authentication/views/profile_screen.dart';
import '../../features/knowledge_hub/views/knowledge_hub_sheet.dart';
import '../../main.dart';

class AppDrawer extends StatefulWidget {
  final ValueNotifier<bool> isBanglaNotifier;
  final UserModel user;
  final int selectedIndex;
  final ValueChanged<int> onSelectFeature;

  const AppDrawer({
    super.key,
    required this.isBanglaNotifier,
    required this.user,
    required this.selectedIndex,
    required this.onSelectFeature,
  });

  @override
  State<AppDrawer> createState() => _AppDrawerState();
}

class _AppDrawerState extends State<AppDrawer> {
  static const String _currentAppVersion = '1.0.1';
  static const String _githubRepoUrl =
      'https://github.com/MamunHosenOffi/krishibondhu';
  static const String _portfolioUrl = 'https://mamun-portfolio-rho.vercel.app';

  bool _isSwitchingRole = false;
  late UserModel _drawerUser;
  Uint8List? _cachedPhotoBytes;
  String _cachedPhotoSource = '';

  @override
  void initState() {
    super.initState();
    _drawerUser = widget.user;
    _syncPhotoCache();
  }

  @override
  void didUpdateWidget(covariant AppDrawer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user != widget.user) {
      _drawerUser = widget.user;
      _syncPhotoCache();
    }
  }

  void _syncPhotoCache() {
    if (_drawerUser.photoBase64 == _cachedPhotoSource) return;
    _cachedPhotoSource = _drawerUser.photoBase64;
    if (_cachedPhotoSource.isEmpty) {
      _cachedPhotoBytes = null;
      return;
    }
    try {
      _cachedPhotoBytes = base64Decode(_cachedPhotoSource);
    } catch (_) {
      _cachedPhotoBytes = null;
    }
  }

  String _cleanLocation() {
    final parts = <String>[];
    for (final raw in [
      _drawerUser.union,
      _drawerUser.upazila,
      _drawerUser.zilla,
    ]) {
      final t = raw.trim();
      if (t.isNotEmpty && !parts.contains(t)) {
        parts.add(t);
      }
    }
    return parts.join(', ');
  }

  Future<void> _openUrl(String url, bool isBn) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isBn ? 'লিংকটি খোলা যায়নি: $url' : 'Could not open link: $url',
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isBn ? 'লিংকটি খোলা যায়নি।' : 'Could not open link.',
            ),
          ),
        );
      }
    }
  }

  void _showAboutDialog(BuildContext rootContext, bool isBn) {
    showDialog<void>(
      context: rootContext,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: [
            const Icon(Icons.info_outline, color: AppColors.primaryGreen),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                isBn ? 'কৃষিবন্ধু সম্পর্কে' : 'About KrishiBondhu',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isBn
                  ? 'কৃষিবন্ধু একটি ওপেন সোর্স স্মার্ট কৃষি সহায়তা অ্যাপ (ভার্সন $_currentAppVersion)। এর মাধ্যমে কৃষকেরা ফসল ব্যবস্থাপনা, আবহাওয়ার পূর্বাভাস, সার ও সেচের হিসাব, বাজারদর তথ্য, কৃত্রিম বুদ্ধিমত্তাভিত্তিক রোগ শনাক্তকরণ, দুর্যোগ সতর্কতা এবং জমির হিসাব করতে পারবেন।'
                  : 'KrishiBondhu is an open-source smart agriculture assistant app (Version $_currentAppVersion). Farmers can manage crops, view weather forecasts, calculate fertilizer and irrigation doses, check market prices, detect plant diseases with AI, receive disaster alerts, and calculate land areas.',
              style: const TextStyle(fontSize: 13.5, height: 1.45),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F172A),
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.open_in_new, size: 18),
                label: Text(isBn ? 'গিটহাবে দেখুন' : 'Open on GitHub'),
                onPressed: () => _openUrl(_githubRepoUrl, isBn),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isBn ? 'বন্ধ করুন' : 'Close'),
          ),
        ],
      ),
    );
  }

  void _showDeveloperDialog(BuildContext rootContext, bool isBn) {
    showDialog<void>(
      context: rootContext,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: [
            const Icon(Icons.code, color: AppColors.primaryGreen),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                isBn ? 'ডেভেলপার তথ্য' : 'Developer Information',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isBn ? 'প্রধান ডেভেলপার' : 'Lead Developer',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.primaryGreen,
              ),
            ),
            const SizedBox(height: 2),
            Text(isBn ? 'মোঃ মামুন হোসেন' : 'Md. Mamun Hosen'),
            Text(
              isBn
                  ? 'ফ্লাটার, ডার্ট, নেক্সটজেএস এবং এআই ডেভেলপার'
                  : 'Flutter, Dart, Next.js & AI Developer',
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              icon: const Icon(Icons.public, size: 18),
              label: Text(isBn ? 'পোর্টফোলিও দেখুন' : 'Visit Portfolio'),
              onPressed: () => _openUrl(_portfolioUrl, isBn),
            ),
            const SizedBox(height: 12),
            Text(
              isBn ? 'দ্বিতীয় ডেভেলপার' : '2nd Developer',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.primaryGreen,
              ),
            ),
            const SizedBox(height: 2),
            Text(isBn ? 'তাসলিমা আক্তার নুপুর' : 'Taslima Akther Nupur'),
            const Divider(height: 20),
            Text(
              isBn
                  ? 'অন্যান্য ডেভেলপার ও অবদানকারী'
                  : 'Other Developers & Contributors',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            const SizedBox(height: 4),
            Text(
              isBn
                  ? '• ওপেন সোর্স কমিউনিটি অবদানকারীগণ\n(গিটহাবে কোড জমা দিয়ে আপনিও যুক্ত হতে পারেন)'
                  : '• Open Source Community Contributors\n(Submit a pull request on GitHub to contribute)',
              style: const TextStyle(fontSize: 12, color: Colors.black87),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isBn ? 'বন্ধ করুন' : 'Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _checkForUpdates(BuildContext rootContext, bool isBn) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('app_config')
          .doc('version')
          .get()
          .timeout(const Duration(seconds: 8));
      if (!rootContext.mounted) return;

      final data = doc.data();
      final latestVersion = (data?['latestVersion'] ?? _currentAppVersion)
          .toString()
          .trim();
      final updateUrl = (data?['downloadUrl'] ?? _githubRepoUrl)
          .toString()
          .trim();
      final notes =
          (data?['releaseNotes'] ??
                  (isBn
                      ? 'ত্রুটি সংশোধন ও নতুন সুবিধা যুক্ত করা হয়েছে।'
                      : 'Bug fixes and new features included.'))
              .toString();

      final hasUpdate =
          latestVersion.isNotEmpty && latestVersion != _currentAppVersion;

      showDialog<void>(
        context: rootContext,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Icon(
                hasUpdate ? Icons.system_update : Icons.check_circle,
                color: hasUpdate ? Colors.orange.shade800 : Colors.green,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isBn ? 'সফটওয়্যার আপডেট' : 'Software Update',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isBn
                    ? 'বর্তমান ভার্সন: $_currentAppVersion'
                    : 'Current Version: $_currentAppVersion',
              ),
              Text(
                isBn
                    ? 'সর্বশেষ ভার্সন: $latestVersion'
                    : 'Latest Version: $latestVersion',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                hasUpdate
                    ? notes
                    : (isBn
                          ? 'আপনি সর্বশেষ ভার্সনটি ব্যবহার করছেন।'
                          : 'You are using the latest version.'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(isBn ? 'বন্ধ করুন' : 'Close'),
            ),
            if (hasUpdate)
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  _openUrl(updateUrl, isBn);
                },
                child: Text(isBn ? 'আপডেট করুন' : 'Update Now'),
              ),
          ],
        ),
      );
    } catch (_) {
      if (!rootContext.mounted) return;
      ScaffoldMessenger.of(rootContext).showSnackBar(
        SnackBar(
          content: Text(
            isBn
                ? 'বর্তমান ভার্সন: $_currentAppVersion (আপডেট যাচাই করা যায়নি)'
                : 'Current Version: $_currentAppVersion (Could not check updates)',
          ),
        ),
      );
    }
  }

  Future<void> _openProfileScreen() async {
    final navigator = Navigator.of(context);
    final updatedUser = await navigator.push<UserModel>(
      MaterialPageRoute(
        builder: (_) => ProfileScreen(
          isBanglaNotifier: widget.isBanglaNotifier,
          user: _drawerUser,
        ),
      ),
    );

    if (updatedUser != null && mounted) {
      setState(() {
        _drawerUser = updatedUser;
        _syncPhotoCache();
      });
    }
  }

  Future<void> _handleViewSwitch(String targetView) async {
    if (_isSwitchingRole || !_drawerUser.isAdmin) return;
    setState(() => _isSwitchingRole = true);

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    try {
      await AuthRepository().switchAdminViewMode(_drawerUser, targetView);
      final updatedUser = _drawerUser.copyWith(role: targetView);

      navigator.pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => targetView == 'Admin'
              ? admin.AdminDashboardScreen(
                  isBanglaNotifier: widget.isBanglaNotifier,
                  user: updatedUser,
                )
              : HomeDashboardScreen(
                  isBanglaNotifier: widget.isBanglaNotifier,
                  user: updatedUser,
                ),
        ),
        (route) => false,
      );
    } catch (e) {
      if (mounted) setState(() => _isSwitchingRole = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  void _closeDrawerAndRun(
    BuildContext drawerCtx,
    void Function(BuildContext rootCtx) action,
  ) {
    final rootCtx = Navigator.of(drawerCtx, rootNavigator: true).context;
    Navigator.pop(drawerCtx);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (rootCtx.mounted) action(rootCtx);
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: widget.isBanglaNotifier,
      builder: (context, isBn, _) {
        final bool isInAdminView =
            _drawerUser.isAdmin && _drawerUser.role == 'Admin';
        final String targetView = isInAdminView ? 'Farmer' : 'Admin';
        final Uint8List? photoBytes = _cachedPhotoBytes;

        final Color headerColor = isInAdminView
            ? (_drawerUser.isSuperAdmin
                  ? Colors.deepOrange.shade800
                  : const Color(0xFF0F766E))
            : const Color(0xFF14532D);

        final String roleLabel = _drawerUser.isSuperAdmin
            ? (isBn ? 'সুপার অ্যাডমিন' : 'Super Admin')
            : (_drawerUser.isAdmin
                  ? (isBn ? 'সাব-অ্যাডমিন' : 'Sub-Admin')
                  : (isBn ? 'কৃষক' : 'Farmer'));

        return Drawer(
          width: (MediaQuery.of(context).size.width * 0.82).clamp(280.0, 340.0),
          backgroundColor: Colors.white,
          child: Column(
            children: [
              // রাউন্ডেড হেডার
              Container(
                width: double.infinity,
                padding: EdgeInsets.fromLTRB(
                  16,
                  MediaQuery.of(context).padding.top + 14,
                  16,
                  20,
                ),
                decoration: BoxDecoration(
                  color: headerColor,
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(22),
                    bottomRight: Radius.circular(22),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                isInAdminView
                                    ? Icons.admin_panel_settings
                                    : Icons.agriculture,
                                color: headerColor,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              isBn ? 'কৃষিবন্ধু' : 'KrishiBondhu',
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                        InkWell(
                          onTap: _openProfileScreen,
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.edit,
                                  color: Colors.white,
                                  size: 11,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  isBn ? 'প্রোফাইল সম্পাদনা' : 'Edit Profile',
                                  style: const TextStyle(
                                    fontSize: 9.5,
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    GestureDetector(
                      onTap: _openProfileScreen,
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 26,
                            backgroundColor: Colors.white,
                            backgroundImage: photoBytes != null
                                ? MemoryImage(photoBytes)
                                : null,
                            child: photoBytes == null
                                ? Icon(
                                    isInAdminView
                                        ? Icons.admin_panel_settings
                                        : Icons.agriculture,
                                    size: 28,
                                    color: headerColor,
                                  )
                                : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${_drawerUser.name} ($roleLabel)',
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.location_on,
                                      size: 12,
                                      color: Colors.white70,
                                    ),
                                    const SizedBox(width: 3),
                                    Expanded(
                                      child: Text(
                                        _cleanLocation(),
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.white.withValues(
                                            alpha: 0.88,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // গ্রুপড ড্রয়ার মেনু
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  children: [
                    _sectionHeader(isBn ? 'আমার খামার' : 'My Farm'),
                    _drawerItem(
                      icon: Icons.person_outline,
                      title: isBn ? 'আমার প্রোফাইল' : 'My Profile',
                      subtitle: isBn
                          ? 'ছবি, তথ্য হালনাগাদ ও সেটিংস'
                          : 'Photo, edit info & settings',
                      color: const Color(0xFF15803D),
                      onTap: _openProfileScreen,
                    ),
                    _languageToggleItem(isBn),
                    _drawerItem(
                      icon: Icons.bar_chart_rounded,
                      title: isBn ? 'খামার বিশ্লেষণ' : 'Farm Analytics',
                      subtitle: isBn
                          ? 'লাভ-ক্ষতি ও খরচের ড্যাশবোর্ড'
                          : 'Profit-loss & expense dashboard',
                      color: const Color(0xFF15803D),
                      onTap: () => _closeDrawerAndRun(
                        context,
                        (_) => widget.onSelectFeature(13),
                      ),
                    ),
                    const Divider(height: 20, color: Color(0xFFE2E8F0)),

                    _sectionHeader(
                      isBn ? 'সেবাসমূহ ও হিসাব' : 'Services & Accounting',
                    ),
                    _drawerItem(
                      icon: Icons.eco_outlined,
                      title: isBn ? 'ফসল ব্যবস্থাপনা' : 'Crop Management',
                      subtitle: isBn
                          ? 'চলমান ও সংগৃহীত ফসল ট্র্যাকিং'
                          : 'Track active & harvested crops',
                      color: const Color(0xFF0D9488),
                      onTap: () => _closeDrawerAndRun(
                        context,
                        (_) => widget.onSelectFeature(1),
                      ),
                    ),
                    _drawerItem(
                      icon: Icons.account_balance_wallet_outlined,
                      title: isBn ? 'খরচ ও লাভ হিসাব' : 'Expense Calculator',
                      subtitle: isBn
                          ? 'দৈনিক ব্যয় ও আয় সংরক্ষণ'
                          : 'Daily income & expense record',
                      color: const Color(0xFF0D9488),
                      onTap: () => _closeDrawerAndRun(
                        context,
                        (_) => widget.onSelectFeature(7),
                      ),
                    ),
                    _drawerItem(
                      icon: Icons.inventory_2_outlined,
                      title: isBn ? 'খামার মজুদ (ইনভেন্টরি)' : 'Farm Inventory',
                      subtitle: isBn
                          ? 'বীজ, সার ও বালাইনাশক হিসাব'
                          : 'Seed, fertilizer & inventory',
                      color: const Color(0xFF0D9488),
                      onTap: () => _closeDrawerAndRun(
                        context,
                        (_) => widget.onSelectFeature(9),
                      ),
                    ),
                    _drawerItem(
                      icon: Icons.sensors,
                      title: isBn
                          ? 'স্মার্ট ফসল পরামর্শ'
                          : 'Smart Crop Advisor',
                      subtitle: isBn
                          ? 'মাটি ও মৌসুমভিত্তিক সেরা ফসল'
                          : 'Soil & seasonal recommendations',
                      color: const Color(0xFF0D9488),
                      onTap: () => _closeDrawerAndRun(
                        context,
                        (_) => widget.onSelectFeature(12),
                      ),
                    ),
                    _drawerItem(
                      icon: Icons.support_agent_outlined,
                      title: isBn ? 'বিশেষজ্ঞ যোগাযোগ' : 'Agri Specialists',
                      subtitle: isBn
                          ? 'কৃষি অফিসারদের সাথে পরামর্শ'
                          : 'Consult with agri officers',
                      color: const Color(0xFF0D9488),
                      onTap: () => _closeDrawerAndRun(
                        context,
                        (_) => widget.onSelectFeature(10),
                      ),
                    ),
                    const Divider(height: 20, color: Color(0xFFE2E8F0)),

                    _sectionHeader(isBn ? 'অ্যাপ ও সহায়তা' : 'App & Support'),
                    if (!_drawerUser.isAdmin && !_drawerUser.isSuperAdmin)
                      _drawerItem(
                        icon: Icons.badge_outlined,
                        title: isBn
                            ? 'সাব-অ্যাডমিনের জন্য আবেদন'
                            : 'Apply for Sub-Admin',
                        subtitle: isBn
                            ? 'ছবি, যোগ্যতা ও Google Meet ইন্টারভিউ'
                            : 'Photo, qualification & interview',
                        color: const Color(0xFF15803D),
                        onTap: () => _closeDrawerAndRun(
                          context,
                          (ctx) => SubAdminApplySheet.show(
                            ctx,
                            isBangla: isBn,
                            user: _drawerUser,
                          ),
                        ),
                      ),
                    _drawerItem(
                      icon: Icons.menu_book_outlined,
                      title: isBn
                          ? 'কৃষি জ্ঞানভাণ্ডার ও টিপস'
                          : 'Knowledge Hub',
                      subtitle: isBn
                          ? 'সরকারি অনুমোদিত PDF গাইড ও টিপস'
                          : 'Govt-approved PDF guides & tips',
                      color: const Color(0xFF64748B),
                      onTap: () => _closeDrawerAndRun(
                        context,
                        (ctx) => KnowledgeHubSheet.show(
                          ctx,
                          isBanglaNotifier: widget.isBanglaNotifier,
                          isAdmin: _drawerUser.isAdmin,
                        ),
                      ),
                    ),
                    _drawerItem(
                      icon: Icons.info_outline,
                      title: isBn ? 'সম্পর্কে' : 'About',
                      subtitle: isBn
                          ? 'অ্যাপ ও ব্যবহারের নিয়মাবলী'
                          : 'App info & guidelines',
                      color: const Color(0xFF64748B),
                      onTap: () => _closeDrawerAndRun(
                        context,
                        (ctx) => _showAboutDialog(ctx, isBn),
                      ),
                    ),
                    _drawerItem(
                      icon: Icons.code,
                      title: isBn ? 'ডেভেলপার তথ্য' : 'Developers',
                      subtitle: isBn
                          ? 'কারিগরি দল ও যোগাযোগ'
                          : 'Developer & open-source links',
                      color: const Color(0xFF64748B),
                      onTap: () => _closeDrawerAndRun(
                        context,
                        (ctx) => _showDeveloperDialog(ctx, isBn),
                      ),
                    ),
                    _drawerItem(
                      icon: Icons.system_update,
                      title: isBn ? 'আপডেট যাচাই' : 'Check Updates',
                      subtitle: isBn
                          ? 'ভার্সন $_currentAppVersion'
                          : 'Version $_currentAppVersion',
                      color: Colors.indigo.shade700,
                      onTap: () => _closeDrawerAndRun(
                        context,
                        (ctx) => _checkForUpdates(ctx, isBn),
                      ),
                    ),
                    if (_drawerUser.isAdmin) ...[
                      const Divider(height: 20, color: Color(0xFFE2E8F0)),
                      ListTile(
                        dense: true,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        leading: _isSwitchingRole
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.deepOrange,
                                ),
                              )
                            : Icon(
                                isInAdminView
                                    ? Icons.agriculture
                                    : Icons.admin_panel_settings,
                                color: Colors.deepOrange,
                              ),
                        title: Text(
                          isBn
                              ? (isInAdminView
                                    ? 'কৃষক ভিউতে যান'
                                    : 'অ্যাডমিন প্যানেলে যান')
                              : 'Switch to $targetView View',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.deepOrange,
                            fontSize: 13,
                          ),
                        ),
                        onTap: _isSwitchingRole
                            ? null
                            : () => _handleViewSwitch(targetView),
                      ),
                    ],
                  ],
                ),
              ),

              // লগআউট বাটন
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () async {
                    final navigator = Navigator.of(context);
                    await AuthRepository().logoutUser();
                    navigator.pushAndRemoveUntil(
                      MaterialPageRoute(
                        builder: (_) => LoginScreen(
                          isBanglaNotifier: widget.isBanglaNotifier,
                        ),
                      ),
                      (route) => false,
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFCA5A5)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.logout,
                          color: Color(0xFFDC2626),
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          isBn ? 'লগআউট' : 'Logout',
                          style: const TextStyle(
                            color: Color(0xFFDC2626),
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 8, bottom: 6, top: 4),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: Color(0xFF64748B),
        ),
      ),
    );
  }

  Widget _drawerItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 8),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  Text(
                    subtitle,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, size: 16, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  Widget _languageToggleItem(bool isBn) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: const Color(0xFF15803D).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.language,
              color: Color(0xFF15803D),
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isBn ? 'ভাষা: বাংলা' : 'Language: English',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                  ),
                ),
                Text(
                  isBn ? 'Change to English' : 'বাংলায় পরিবর্তন করুন',
                  style: TextStyle(fontSize: 10.5, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: isBn,
            activeTrackColor: const Color(0xFF15803D),
            onChanged: (val) => widget.isBanglaNotifier.value = val,
          ),
        ],
      ),
    );
  }
}
