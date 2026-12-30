import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/services/weather_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../authentication/models/user_model.dart';

class HomeScreen extends StatefulWidget {
  final ValueNotifier<bool> isBanglaNotifier;
  final UserModel user;
  final WeatherData? weather;
  final bool isWeatherLoading;
  final VoidCallback onRefreshWeather;
  final VoidCallback onOpenLandCalculator;
  final VoidCallback onOpenNotifications;
  final VoidCallback onOpenKnowledgeHub;
  final ValueChanged<int> onNavigate;

  const HomeScreen({
    super.key,
    required this.isBanglaNotifier,
    required this.user,
    required this.weather,
    required this.isWeatherLoading,
    required this.onRefreshWeather,
    required this.onOpenLandCalculator,
    required this.onOpenNotifications,
    required this.onOpenKnowledgeHub,
    required this.onNavigate,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;
  late final Animation<double> _pulseAnim;

  Uint8List? _cachedPhotoBytes;
  String _cachedPhotoSource = '';

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _pulseAnim = CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut);
    _syncPhotoCache();
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user.photoBase64 != widget.user.photoBase64) {
      _syncPhotoCache();
    }
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _syncPhotoCache() {
    if (widget.user.photoBase64 == _cachedPhotoSource) return;
    _cachedPhotoSource = widget.user.photoBase64;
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
    for (final raw in [widget.user.upazila, widget.user.zilla]) {
      final t = raw.trim();
      if (t.isNotEmpty && !parts.contains(t)) {
        parts.add(t);
      }
    }
    return parts.join(', ');
  }

  bool _isNightNow() {
    final hour = DateTime.now().hour;
    return hour >= 18 || hour < 5;
  }

  Widget _fadeSlideIn(Widget child, {int delayMs = 0}) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 350 + delayMs),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 14 * (1 - value)),
            child: child,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: widget.isBanglaNotifier,
      builder: (context, isBn, _) {
        return SafeArea(
          child: RefreshIndicator(
            color: AppColors.primaryGreen,
            onRefresh: () async => widget.onRefreshWeather(),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final double width = constraints.maxWidth;
                final bool isWide = width >= 780;
                final double hPad = width >= 900 ? 24 : 16;

                return SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 14),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1120),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _fadeSlideIn(_buildHeader(context, isBn), delayMs: 0),
                          const SizedBox(height: 16),
                          _fadeSlideIn(
                            _buildSummaryAndDisasterRow(isBn),
                            delayMs: 80,
                          ),
                          const SizedBox(height: 14),
                          _fadeSlideIn(
                            isWide
                                ? Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        flex: 6,
                                        child: _buildWeatherCard(isBn),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        flex: 5,
                                        child: _buildAiHeroBanner(isBn),
                                      ),
                                    ],
                                  )
                                : Column(
                                    children: [
                                      _buildWeatherCard(isBn),
                                      const SizedBox(height: 14),
                                      _buildAiHeroBanner(isBn),
                                    ],
                                  ),
                            delayMs: 140,
                          ),
                          const SizedBox(height: 22),
                          _fadeSlideIn(
                            _buildServicesGrid(context, isBn, width),
                            delayMs: 220,
                          ),
                          const SizedBox(height: 22),
                          _fadeSlideIn(
                            _buildExpertAdviceSection(isBn, width),
                            delayMs: 300,
                          ),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  // ১. হেডার: মেনু + নাম/লোকেশন + প্রোফাইল ছবি + নোটিফিকেশন
  Widget _buildHeader(BuildContext context, bool isBn) {
    final photoBytes = _cachedPhotoBytes;

    return Row(
      children: [
        Builder(
          builder: (ctx) => InkWell(
            onTap: () => Scaffold.of(ctx).openDrawer(),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF14532D),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.menu, color: Colors.white, size: 22),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isBn
                    ? 'স্বাগতম, ${widget.user.name}'
                    : 'Welcome, ${widget.user.name}',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  const Icon(
                    Icons.location_on,
                    size: 13,
                    color: Color(0xFF15803D),
                  ),
                  const SizedBox(width: 3),
                  Expanded(
                    child: Text(
                      _cleanLocation(),
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFF15803D), width: 1.5),
            color: const Color(0xFFDCFCE7),
          ),
          child: ClipOval(
            child: photoBytes != null
                ? Image.memory(
                    photoBytes,
                    fit: BoxFit.cover,
                    width: 40,
                    height: 40,
                  )
                : const Icon(Icons.person, color: Color(0xFF14532D), size: 22),
          ),
        ),
        const SizedBox(width: 8),
        ValueListenableBuilder<int>(
          valueListenable: NotificationService().unreadCount,
          builder: (context, unreadCount, _) {
            return _headerIconBtn(
              icon: Icons.notifications_none_rounded,
              tooltip: isBn ? 'নোটিফিকেশন' : 'Notifications',
              badgeCount: unreadCount,
              onTap: widget.onOpenNotifications,
            );
          },
        ),
      ],
    );
  }

  Widget _headerIconBtn({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    int badgeCount = 0,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(icon, color: const Color(0xFF1E293B), size: 21),
              if (badgeCount > 0)
                Positioned(
                  top: -5,
                  right: -5,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 1.5,
                    ),
                    decoration: const BoxDecoration(
                      color: Color(0xFFDC2626),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      badgeCount > 9 ? '9+' : '$badgeCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 8.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ২. পাশাপাশি ২টি কার্ড: খামার ব্যালেন্স ও সামারি | দুর্যোগ সতর্কতা
  Widget _buildSummaryAndDisasterRow(bool isBn) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: InkWell(
              onTap: () => widget.onNavigate(13),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                constraints: const BoxConstraints(minHeight: 96),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.trending_up_rounded,
                            color: Color(0xFF15803D),
                            size: 18,
                          ),
                        ),
                        const Icon(
                          Icons.arrow_forward_ios,
                          size: 12,
                          color: Color(0xFF94A3B8),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isBn ? 'খামার ব্যালেন্স' : 'Farm Balance',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isBn ? 'লাভ-ক্ষতি ও সামারি' : 'Profit & summary',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: InkWell(
              onTap: () => widget.onNavigate(6),
              borderRadius: BorderRadius.circular(14),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: FadeTransition(
                      opacity: Tween<double>(
                        begin: 0.35,
                        end: 1.0,
                      ).animate(_pulseAnim),
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEE2E2),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: const Color(0xFFEF4444),
                            width: 1.3,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Container(
                    constraints: const BoxConstraints(minHeight: 96),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFFFCA5A5).withValues(alpha: 0.6),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            ScaleTransition(
                              scale: Tween<double>(
                                begin: 1.0,
                                end: 1.08,
                              ).animate(_pulseAnim),
                              child: Container(
                                padding: const EdgeInsets.all(7),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.78),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.warning_amber_rounded,
                                  color: Color(0xFFDC2626),
                                  size: 18,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.arrow_forward_ios,
                              size: 12,
                              color: Color(0xFFDC2626),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isBn ? 'দুর্যোগ সতর্কতা' : 'Disaster Alert',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF991B1B),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              isBn
                                  ? 'ঝড়, বন্যা ও জরুরি বার্তা'
                                  : 'Storm & emergency',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFFB91C1C),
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
          ),
        ],
      ),
    );
  }

  // ৩. ডাইনামিক আবহাওয়া কার্ড
  Widget _buildWeatherCard(bool isBn) {
    final bool isNight = _isNightNow();
    final conditionText =
        widget.weather?.conditionLabel(false).toLowerCase() ?? '';
    final isRain =
        conditionText.contains('rain') || conditionText.contains('drizzle');
    final isCloudy =
        conditionText.contains('cloud') ||
        conditionText.contains('fog') ||
        conditionText.contains('mist') ||
        conditionText.contains('haze');

    final List<Color> bgColors;
    final Color borderColor;
    final IconData weatherIcon;
    final Color iconColor;
    final Color textColor;
    final Color subTextColor;

    if (isRain) {
      bgColors = const [Color(0xFFE0F2FE), Color(0xFFF0F9FF)];
      borderColor = const Color(0xFFBAE6FD);
      weatherIcon = Icons.grain_rounded;
      iconColor = const Color(0xFF0284C7);
      textColor = const Color(0xFF0F172A);
      subTextColor = const Color(0xFF475569);
    } else if (isNight) {
      bgColors = const [Color(0xFF0F172A), Color(0xFF1E293B)];
      borderColor = const Color(0xFF334155);
      weatherIcon = Icons.nightlight_round;
      iconColor = const Color(0xFFFDE047);
      textColor = Colors.white;
      subTextColor = Colors.white70;
    } else if (isCloudy) {
      bgColors = const [Color(0xFFE2E8F0), Color(0xFFF8FAFC)];
      borderColor = const Color(0xFFCBD5E1);
      weatherIcon = Icons.cloud_rounded;
      iconColor = const Color(0xFF64748B);
      textColor = const Color(0xFF0F172A);
      subTextColor = const Color(0xFF475569);
    } else {
      bgColors = const [Color(0xFFEBF7EE), Colors.white];
      borderColor = const Color(0xFFDCF2E2);
      weatherIcon = Icons.wb_sunny_rounded;
      iconColor = Colors.amber;
      textColor = const Color(0xFF0F172A);
      subTextColor = const Color(0xFF475569);
    }

    return InkWell(
      onTap: () => widget.onNavigate(2),
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: bgColors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 14,
                        color: isNight
                            ? Colors.white70
                            : const Color(0xFF15803D),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          isBn
                              ? 'আজকের আবহাওয়া (${widget.user.upazila})'
                              : "Today's Weather (${widget.user.upazila})",
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: subTextColor,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (widget.weather != null) ...[
                    Text(
                      '${widget.weather!.currentTemp.round()}°C • ${widget.weather!.conditionLabel(isBn)}',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      isBn
                          ? 'আর্দ্রতা: ${widget.weather!.humidity}% • বাতাস: ${widget.weather!.windSpeed.round()} কিমি/ঘ'
                          : 'Humidity: ${widget.weather!.humidity}% • Wind: ${widget.weather!.windSpeed.round()} km/h',
                      style: TextStyle(fontSize: 11.5, color: subTextColor),
                    ),
                  ] else
                    Text(
                      widget.isWeatherLoading
                          ? (isBn
                                ? 'লাইভ আবহাওয়া লোড হচ্ছে...'
                                : 'Loading live weather...')
                          : (isBn
                                ? 'লাইভ পূর্বাভাস দেখতে ট্যাপ করুন'
                                : 'Tap to view live forecast'),
                      style: TextStyle(fontSize: 12.5, color: subTextColor),
                    ),
                ],
              ),
            ),
            Column(
              children: [
                SlideTransition(
                  position: Tween<Offset>(
                    begin: Offset.zero,
                    end: const Offset(0, -0.06),
                  ).animate(_pulseAnim),
                  child: Icon(weatherIcon, color: iconColor, size: 42),
                ),
                const SizedBox(height: 4),
                InkWell(
                  onTap: widget.onRefreshWeather,
                  child: CircleAvatar(
                    radius: 12,
                    backgroundColor: isNight
                        ? Colors.white.withValues(alpha: 0.16)
                        : Colors.white,
                    child: Icon(
                      Icons.sync,
                      size: 14,
                      color: isNight ? Colors.white : Colors.grey.shade700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ৪. AI রোগ ও সমাধান স্ক্যানার হিরো ব্যানার
  Widget _buildAiHeroBanner(bool isBn) {
    return InkWell(
      onTap: () => widget.onNavigate(5),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF14532D), Color(0xFF16A34A)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF15803D).withValues(alpha: 0.22),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            ScaleTransition(
              scale: Tween<double>(begin: 1.0, end: 1.08).animate(_pulseAnim),
              child: Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.center_focus_strong,
                  color: Colors.white,
                  size: 25,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isBn
                        ? 'AI রোগ ও সমাধান স্ক্যানার'
                        : 'AI Disease & Solution Scanner',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    isBn
                        ? 'গাছের ছবি তুলে তাৎক্ষণিক রোগ ও প্রতিকার জানুন'
                        : 'Take a plant photo for instant diagnosis',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 15),
          ],
        ),
      ),
    );
  }

  List<_ServiceItem> _getAllServices(bool isBn) {
    return [
      _ServiceItem(
        title: isBn ? 'বাজারদর' : 'Market',
        icon: Icons.storefront_rounded,
        color: const Color(0xFFD97706),
        bgColor: const Color(0xFFFEF3C7),
        onTap: () => widget.onNavigate(4),
      ),
      _ServiceItem(
        title: isBn ? 'ফসল ব্যবস্থাপনা' : 'Crops',
        icon: Icons.eco_rounded,
        color: const Color(0xFF15803D),
        bgColor: const Color(0xFFDCFCE7),
        onTap: () => widget.onNavigate(1),
      ),
      _ServiceItem(
        title: isBn ? 'সার ও সেচ' : 'Irrigation',
        icon: Icons.water_drop_rounded,
        color: const Color(0xFF0891B2),
        bgColor: const Color(0xFFCFFAFE),
        onTap: () => widget.onNavigate(3),
      ),
      _ServiceItem(
        title: isBn ? 'খরচ ও লাভ' : 'Expenses',
        icon: Icons.account_balance_wallet_rounded,
        color: const Color(0xFFEA580C),
        bgColor: const Color(0xFFFFEDD5),
        onTap: () => widget.onNavigate(7),
      ),
      _ServiceItem(
        title: isBn ? 'খামার মজুদ' : 'Inventory',
        icon: Icons.inventory_2_rounded,
        color: const Color(0xFF7C3AED),
        bgColor: const Color(0xFFEDE9FE),
        onTap: () => widget.onNavigate(9),
      ),
      _ServiceItem(
        title: isBn ? 'কাজের রিমাইন্ডার' : 'Reminders',
        icon: Icons.event_note_rounded,
        color: const Color(0xFF16A34A),
        bgColor: const Color(0xFFDCFCE7),
        onTap: () => widget.onNavigate(8),
      ),
      _ServiceItem(
        title: isBn ? 'জমির হিসাব' : 'Land Calc',
        icon: Icons.calculate_rounded,
        color: const Color(0xFF2563EB),
        bgColor: const Color(0xFFDBEAFE),
        onTap: widget.onOpenLandCalculator,
      ),
      _ServiceItem(
        title: isBn ? 'জ্ঞানভাণ্ডার' : 'Knowledge',
        icon: Icons.menu_book_rounded,
        color: const Color(0xFF6D28D9),
        bgColor: const Color(0xFFF3E8FF),
        onTap: widget.onOpenKnowledgeHub,
      ),
      _ServiceItem(
        title: isBn ? 'AI রোগ স্ক্যান' : 'AI Scan',
        icon: Icons.center_focus_strong,
        color: const Color(0xFF4F46E5),
        bgColor: const Color(0xFFE0E7FF),
        onTap: () => widget.onNavigate(5),
      ),
      _ServiceItem(
        title: isBn ? 'স্মার্ট পরামর্শ' : 'Crop Advisor',
        icon: Icons.sensors,
        color: const Color(0xFF0D9488),
        bgColor: const Color(0xFFCCFBF1),
        onTap: () => widget.onNavigate(12),
      ),
      _ServiceItem(
        title: isBn ? 'রোগ গাইড' : 'Disease Guide',
        icon: Icons.healing_outlined,
        color: const Color(0xFF15803D),
        bgColor: const Color(0xFFDCFCE7),
        onTap: () => widget.onNavigate(11),
      ),
      _ServiceItem(
        title: isBn ? 'বিশেষজ্ঞ' : 'Specialists',
        icon: Icons.headset_mic_outlined,
        color: const Color(0xFF2563EB),
        bgColor: const Color(0xFFDBEAFE),
        onTap: () => widget.onNavigate(10),
      ),
      _ServiceItem(
        title: isBn ? 'আবহাওয়া' : 'Weather',
        icon: Icons.wb_sunny_rounded,
        color: const Color(0xFFD97706),
        bgColor: const Color(0xFFFEF3C7),
        onTap: () => widget.onNavigate(2),
      ),
      _ServiceItem(
        title: isBn ? 'দুর্যোগ সতর্কতা' : 'Alerts',
        icon: Icons.warning_amber_rounded,
        color: const Color(0xFFDC2626),
        bgColor: const Color(0xFFFEE2E2),
        onTap: () => widget.onNavigate(6),
      ),
      _ServiceItem(
        title: isBn ? 'বিশ্লেষণ' : 'Analytics',
        icon: Icons.bar_chart_rounded,
        color: const Color(0xFF3730A3),
        bgColor: const Color(0xFFE0E7FF),
        onTap: () => widget.onNavigate(13),
      ),
    ];
  }

  void _showAllServicesSheet(BuildContext context, bool isBn) {
    final allServices = _getAllServices(isBn);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.65,
          minChildSize: 0.45,
          maxChildSize: 0.9,
          builder: (_, scrollCtrl) {
            return LayoutBuilder(
              builder: (context, sheetConstraints) {
                final double w = sheetConstraints.maxWidth;
                final int cols = w >= 900 ? 5 : (w >= 600 ? 4 : 3);

                return Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                  child: Column(
                    children: [
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            isBn
                                ? 'সকল কৃষি সেবা ও পরামর্শ'
                                : 'All Agriculture Services',
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, size: 20),
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                      const Divider(height: 16, color: Color(0xFFE2E8F0)),
                      Expanded(
                        child: GridView.builder(
                          controller: scrollCtrl,
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: cols,
                                crossAxisSpacing: 10,
                                mainAxisSpacing: 10,
                                childAspectRatio: 0.98,
                              ),
                          itemCount: allServices.length,
                          itemBuilder: (context, index) {
                            final s = allServices[index];
                            return InkWell(
                              onTap: () {
                                Navigator.pop(ctx);
                                s.onTap();
                              },
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: const Color(0xFFE2E8F0),
                                  ),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: s.bgColor,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        s.icon,
                                        color: s.color,
                                        size: 22,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                      ),
                                      child: Text(
                                        s.title,
                                        textAlign: TextAlign.center,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF1E293B),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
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
      },
    );
  }

  Widget _buildServicesGrid(BuildContext context, bool isBn, double width) {
    final bool isDesktop = width >= 960;
    final int crossCount = isDesktop ? 8 : (width >= 640 ? 6 : 4);
    final services = isDesktop
        ? _getAllServices(isBn)
        : _getAllServices(isBn).take(8).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              isBn ? 'কৃষি সেবাসমূহ' : 'Agriculture Services',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0F172A),
              ),
            ),
            TextButton(
              onPressed: () => _showAllServicesSheet(context, isBn),
              child: Text(
                isBn ? 'সব দেখুন' : 'See All',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFF15803D),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossCount,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: isDesktop ? 0.96 : 0.88,
          ),
          itemCount: services.length,
          itemBuilder: (context, index) {
            final s = services[index];
            return InkWell(
              onTap: s.onTap,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: s.bgColor,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(s.icon, color: s.color, size: 20),
                    ),
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        s.title,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF334155),
                        ),
                      ),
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

  Widget _buildExpertAdviceSection(bool isBn, double width) {
    final cards = [
      _adviceCard(
        title: isBn ? 'স্মার্ট ফসল পরামর্শ' : 'Smart Crop Recommendation',
        subtitle: isBn
            ? 'মাটি ও মৌসুম অনুযায়ী উপযোগী ফসলের পরামর্শ'
            : 'Soil & season-based crop recommendation',
        icon: Icons.sensors,
        iconColor: const Color(0xFF0D9488),
        bgIconColor: const Color(0xFFCCFBF1),
        tag: isBn ? 'AI + তথ্য' : 'Smart',
        onTap: () => widget.onNavigate(12),
      ),
      _adviceCard(
        title: isBn ? 'ফসলের রোগ ও প্রতিকার গাইড' : 'Crop Disease Guide',
        subtitle: isBn
            ? 'BRRI/BARI/FAO নির্দেশিকা — অফলাইনেও পড়ুন'
            : 'BRRI/BARI/FAO verified — offline ready',
        icon: Icons.healing_outlined,
        iconColor: const Color(0xFF15803D),
        bgIconColor: const Color(0xFFDCFCE7),
        tag: isBn ? 'অফলাইন' : 'Offline',
        onTap: () => widget.onNavigate(11),
      ),
      _adviceCard(
        title: isBn ? 'কৃষি বিশেষজ্ঞ পরামর্শ' : 'Agricultural Specialists',
        subtitle: isBn
            ? 'সরাসরি কৃষি অফিসার ও বিশেষজ্ঞদের সাথে যোগাযোগ'
            : 'Direct consult with agri officers',
        icon: Icons.headset_mic_outlined,
        iconColor: const Color(0xFF2563EB),
        bgIconColor: const Color(0xFFDBEAFE),
        tag: isBn ? 'লাইভ' : 'Live',
        onTap: () => widget.onNavigate(10),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isBn ? 'বিশেষজ্ঞ ও পরামর্শ' : 'Expert & Recommendation',
          style: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.bold,
            color: Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 10),
        if (width >= 900)
          Row(
            children: [
              Expanded(child: cards[0]),
              const SizedBox(width: 12),
              Expanded(child: cards[1]),
              const SizedBox(width: 12),
              Expanded(child: cards[2]),
            ],
          )
        else
          Column(
            children: [
              cards[0],
              const SizedBox(height: 8),
              cards[1],
              const SizedBox(height: 8),
              cards[2],
            ],
          ),
      ],
    );
  }

  Widget _adviceCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required Color bgIconColor,
    required String tag,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: bgIconColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: iconColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          tag,
                          style: TextStyle(
                            fontSize: 9,
                            color: iconColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.arrow_forward_ios, size: 13, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}

class _ServiceItem {
  final String title;
  final IconData icon;
  final Color color;
  final Color bgColor;
  final VoidCallback onTap;

  _ServiceItem({
    required this.title,
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.onTap,
  });
}
