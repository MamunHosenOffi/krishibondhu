import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AlertRouteTarget {
  disaster('disaster'),
  market('market'),
  tips('tips'),
  reminder('reminder'),
  inventory('inventory'),
  weather('weather'),
  home('home');

  final String payload;
  const AlertRouteTarget(this.payload);

  static AlertRouteTarget fromPayload(String? raw) {
    return AlertRouteTarget.values.firstWhere(
      (e) => e.payload == raw,
      orElse: () => AlertRouteTarget.home,
    );
  }
}

class AppAlertItem {
  final String id;
  final String title;
  final String body;
  final IconData icon;
  final Color color;
  final DateTime createdAt;
  final AlertRouteTarget target;

  const AppAlertItem({
    required this.id,
    required this.title,
    required this.body,
    required this.icon,
    required this.color,
    required this.createdAt,
    this.target = AlertRouteTarget.home,
  });
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  static const String _seenIdsPrefsKey = 'kb_seen_alert_ids_v1';
  static const String _channelId = 'krishibondhu_alerts';

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;
  final List<StreamSubscription<dynamic>> _subs = [];

  void Function(AlertRouteTarget target)? onNotificationTap;
  AlertRouteTarget? _pendingLaunchTarget;

  final Set<String> _seenAlertIds = {};
  final ValueNotifier<List<AppAlertItem>> activeAlerts = ValueNotifier([]);
  final ValueNotifier<int> unreadCount = ValueNotifier(0);

  void setInitialLaunchRoute(String? rawRoute) {
    if (rawRoute == null || rawRoute.trim().isEmpty) return;
    _pendingLaunchTarget = AlertRouteTarget.fromPayload(rawRoute.trim());
  }

  void consumePendingLaunchTarget() {
    final target = _pendingLaunchTarget;
    _pendingLaunchTarget = null;
    if (target != null) {
      onNotificationTap?.call(target);
    }
  }

  Future<void> _loadSeenIds() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_seenIdsPrefsKey) ?? const [];
      _seenAlertIds
        ..clear()
        ..addAll(saved);
    } catch (_) {}
  }

  Future<void> _persistSeenId(String id) async {
    _seenAlertIds.add(id);
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = _seenAlertIds.toList();
      final trimmed = list.length > 250
          ? list.sublist(list.length - 250)
          : list;
      await prefs.setStringList(_seenIdsPrefsKey, trimmed);
    } catch (_) {}
  }

  bool _isRecruitmentNewsValidForUser(Map<String, dynamic> data, String zilla) {
    if (data['active'] == false) return false;

    final deadline = data['deadlineAt'];
    if (deadline is Timestamp && deadline.toDate().isBefore(DateTime.now())) {
      return false;
    }

    final target = (data['targetZilla'] ?? 'All').toString().trim();
    if (target.isEmpty || target.toLowerCase() == 'all') return true;
    return target.toLowerCase() == zilla.trim().toLowerCase();
  }

  void _handlePayload(String? payload) {
    if (payload == null || payload.trim().isEmpty) return;
    final target = AlertRouteTarget.fromPayload(payload.trim());
    if (onNotificationTap != null) {
      onNotificationTap!(target);
    } else {
      _pendingLaunchTarget = target;
    }
  }

  void _pushAlert(
    AppAlertItem item, {
    required bool isNewEvent,
    bool showPhoneNotif = false,
  }) {
    final exists = activeAlerts.value.any((a) => a.id == item.id);
    if (!exists) {
      final merged = [item, ...activeAlerts.value]
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      activeAlerts.value = merged.take(40).toList();
    }

    if (isNewEvent && !_seenAlertIds.contains(item.id)) {
      unreadCount.value += 1;
      _persistSeenId(item.id);
      if (showPhoneNotif) {
        showPhoneNotification(
          title: item.title,
          body: item.body,
          target: item.target,
        );
      }
    }
  }

  void markAllRead() {
    unreadCount.value = 0;
    for (final item in activeAlerts.value) {
      _persistSeenId(item.id);
    }
  }

  Future<void> initAndRequestPermission(
    String userUid, {
    String userZilla = '',
    void Function(AlertRouteTarget target)? onTapRoute,
  }) async {
    if (onTapRoute != null) {
      onNotificationTap = onTapRoute;
    }
    await _loadSeenIds();

    if (!kIsWeb && !_isInitialized) {
      const androidSettings = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );
      const initSettings = InitializationSettings(android: androidSettings);
      await _localNotifications.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (response) {
          _handlePayload(response.payload);
        },
      );

      final launchDetails = await _localNotifications
          .getNotificationAppLaunchDetails();
      if (launchDetails?.didNotificationLaunchApp == true) {
        setInitialLaunchRoute(launchDetails?.notificationResponse?.payload);
      }

      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidPlugin?.requestNotificationsPermission();

      const channel = AndroidNotificationChannel(
        _channelId,
        'KrishiBondhu Updates',
        description:
            'দুর্যোগ সতর্কতা, বাজারদর, কৃষি টিপস, নিয়োগ নিউজ, রিমাইন্ডার ও মজুদ আপডেট',
        importance: Importance.max,
      );
      await androidPlugin?.createNotificationChannel(channel);
      _isInitialized = true;
    }

    if (!kIsWeb) {
      try {
        final messaging = FirebaseMessaging.instance;
        await messaging.requestPermission(
          alert: true,
          badge: true,
          sound: true,
        );

        FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
          _handlePayload(message.data['route']?.toString());
        });

        FirebaseMessaging.onMessage.listen((RemoteMessage message) {
          final n = message.notification;
          if (n == null) return;
          final title = n.title ?? 'কৃষিবন্ধু আপডেট';
          final body = n.body ?? '';
          final target = AlertRouteTarget.fromPayload(
            message.data['route']?.toString(),
          );
          final id =
              'fcm_${message.messageId ?? DateTime.now().millisecondsSinceEpoch}';
          _pushAlert(
            AppAlertItem(
              id: id,
              title: title,
              body: body,
              icon: Icons.notifications_active_rounded,
              color: const Color(0xFF15803D),
              createdAt: DateTime.now(),
              target: target,
            ),
            isNewEvent: true,
            showPhoneNotif: true,
          );
        });
      } catch (_) {}
    }

    _startModuleListeners(userUid, userZilla);
  }

  void _startModuleListeners(String userUid, String userZilla) {
    cancelSubscriptions();

    // 0. Sub-Admin Recruitment News
    bool firstRecruitment = true;
    _subs.add(
      FirebaseFirestore.instance
          .collection('sub_admin_recruitment_news')
          .limit(20)
          .snapshots()
          .listen((snapshot) {
            final isInitial = firstRecruitment;
            firstRecruitment = false;

            final addedIds = <String>{
              for (final c in snapshot.docChanges)
                if (c.type == DocumentChangeType.added) c.doc.id,
            };

            for (final doc in snapshot.docs) {
              final data = doc.data();
              final alertId = 'recruitment_${doc.id}';

              if (!_isRecruitmentNewsValidForUser(data, userZilla)) {
                activeAlerts.value = activeAlerts.value
                    .where((a) => a.id != alertId)
                    .toList();
                continue;
              }

              final title = (data['title'] ?? 'সাব-অ্যাডমিন নিয়োগ আপডেট')
                  .toString();
              final body = (data['message'] ?? '').toString();
              final created = (data['createdAt'] is Timestamp)
                  ? (data['createdAt'] as Timestamp).toDate()
                  : DateTime.now();

              final isLiveAdded = !isInitial && addedIds.contains(doc.id);
              final isUnseenInitial =
                  isInitial && !_seenAlertIds.contains(alertId);

              _pushAlert(
                AppAlertItem(
                  id: alertId,
                  title: title,
                  body: body,
                  icon: Icons.campaign_rounded,
                  color: const Color(0xFF0D9488),
                  createdAt: created,
                  target: AlertRouteTarget.home,
                ),
                isNewEvent: isLiveAdded || isUnseenInitial,
                showPhoneNotif: isLiveAdded || isUnseenInitial,
              );
            }
          }, onError: (_) {}),
    );

    // 1. Disaster Alerts
    bool firstDisaster = true;
    _subs.add(
      FirebaseFirestore.instance
          .collection('disaster_alerts')
          .limit(15)
          .snapshots()
          .listen((snapshot) {
            final isInitial = firstDisaster;
            firstDisaster = false;
            final addedIds = <String>{
              for (final c in snapshot.docChanges)
                if (c.type == DocumentChangeType.added) c.doc.id,
            };
            for (final doc in snapshot.docs) {
              final data = doc.data();
              final alertId = 'disaster_${doc.id}';
              final title =
                  (data['titleBn'] ?? data['title'] ?? 'জরুরি সতর্কতা')
                      .toString();
              final body =
                  (data['descriptionBn'] ??
                          data['description'] ??
                          data['details'] ??
                          '')
                      .toString();
              final created = (data['createdAt'] is Timestamp)
                  ? (data['createdAt'] as Timestamp).toDate()
                  : DateTime.now();

              final isLiveAdded = !isInitial && addedIds.contains(doc.id);
              final isUnseenInitial =
                  isInitial && !_seenAlertIds.contains(alertId);

              _pushAlert(
                AppAlertItem(
                  id: alertId,
                  title: title,
                  body: body,
                  icon: Icons.warning_amber_rounded,
                  color: const Color(0xFFDC2626),
                  createdAt: created,
                  target: AlertRouteTarget.disaster,
                ),
                isNewEvent: isLiveAdded || isUnseenInitial,
                showPhoneNotif: isLiveAdded || isUnseenInitial,
              );
            }
          }, onError: (_) {}),
    );

    // 2. Market Prices
    bool firstMarket = true;
    _subs.add(
      FirebaseFirestore.instance
          .collection('market_prices')
          .limit(15)
          .snapshots()
          .listen((snapshot) {
            final isInitial = firstMarket;
            firstMarket = false;
            for (final change in snapshot.docChanges) {
              if (change.type == DocumentChangeType.removed) continue;
              final data = change.doc.data();
              if (data == null) continue;
              final crop = (data['cropNameBn'] ?? data['cropName'] ?? 'ফসল')
                  .toString();
              final price = (data['pricePerKg'] ?? '').toString();
              final version = (data['updatedAt'] is Timestamp)
                  ? (data['updatedAt'] as Timestamp).millisecondsSinceEpoch
                  : price.hashCode;
              final id = 'market_${change.doc.id}_$version';
              final isLiveChange =
                  !isInitial &&
                  (change.type == DocumentChangeType.added ||
                      change.type == DocumentChangeType.modified);
              _pushAlert(
                AppAlertItem(
                  id: id,
                  title: 'বাজারদর আপডেট',
                  body: '$crop: ৳$price / কেজি',
                  icon: Icons.storefront_rounded,
                  color: const Color(0xFFD97706),
                  createdAt: DateTime.now(),
                  target: AlertRouteTarget.market,
                ),
                isNewEvent: isLiveChange,
                showPhoneNotif: isLiveChange,
              );
            }
          }, onError: (_) {}),
    );

    // 3. Knowledge Hub / Admin Tips
    bool firstTips = true;
    _subs.add(
      FirebaseFirestore.instance
          .collection('agriculture_tips')
          .limit(10)
          .snapshots()
          .listen((snapshot) {
            final isInitial = firstTips;
            firstTips = false;
            final addedIds = <String>{
              for (final c in snapshot.docChanges)
                if (c.type == DocumentChangeType.added) c.doc.id,
            };
            for (final doc in snapshot.docs) {
              final data = doc.data();
              final alertId = 'tip_${doc.id}';
              final title =
                  (data['titleBn'] ?? data['title'] ?? 'নতুন কৃষি পরামর্শ')
                      .toString();
              final body =
                  (data['descriptionBn'] ??
                          data['description'] ??
                          data['details'] ??
                          '')
                      .toString();
              final isLiveAdded = !isInitial && addedIds.contains(doc.id);
              final isUnseenInitial =
                  isInitial && !_seenAlertIds.contains(alertId);

              _pushAlert(
                AppAlertItem(
                  id: alertId,
                  title: 'নতুন কৃষি টিপস: $title',
                  body: body,
                  icon: Icons.menu_book_rounded,
                  color: const Color(0xFF4F46E5),
                  createdAt: DateTime.now(),
                  target: AlertRouteTarget.tips,
                ),
                isNewEvent: isLiveAdded || isUnseenInitial,
                showPhoneNotif: isLiveAdded || isUnseenInitial,
              );
            }
          }, onError: (_) {}),
    );

    // 4. Task Reminders
    _subs.add(
      FirebaseFirestore.instance
          .collection('farmer_reminders')
          .where('userId', isEqualTo: userUid)
          .where('isCompleted', isEqualTo: false)
          .snapshots()
          .listen((snapshot) {
            final now = DateTime.now();
            final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);
            for (final doc in snapshot.docs) {
              final data = doc.data();
              final rawDue = data['dueDate'];
              final due = rawDue is Timestamp ? rawDue.toDate() : null;
              if (due == null || due.isAfter(todayEnd)) continue;

              final id = 'task_${doc.id}_${now.year}_${now.month}_${now.day}';
              _pushAlert(
                AppAlertItem(
                  id: id,
                  title: 'কাজের রিমাইন্ডার',
                  body: (data['title'] ?? 'আজকের কাজ সম্পন্ন করুন।').toString(),
                  icon: Icons.event_note_rounded,
                  color: const Color(0xFF15803D),
                  createdAt: due,
                  target: AlertRouteTarget.reminder,
                ),
                isNewEvent: true,
                showPhoneNotif: true,
              );
            }
          }, onError: (_) {}),
    );

    // 5. Inventory Low Stock
    _subs.add(
      FirebaseFirestore.instance
          .collection('farmer_inventory')
          .where('userId', isEqualTo: userUid)
          .snapshots()
          .listen((snapshot) {
            for (final doc in snapshot.docs) {
              final data = doc.data();
              final qty = (data['quantity'] is num)
                  ? (data['quantity'] as num).toDouble()
                  : 0.0;
              final threshold = (data['lowStockThreshold'] is num)
                  ? (data['lowStockThreshold'] as num).toDouble()
                  : 5.0;
              if (qty > threshold) continue;

              final name = (data['name'] ?? '').toString();
              final unit = (data['unit'] ?? '').toString();
              final id = 'inv_${doc.id}_${qty.toStringAsFixed(1)}';
              _pushAlert(
                AppAlertItem(
                  id: id,
                  title: 'কম মজুদ সতর্কতা',
                  body: '"$name" কমে $qty $unit হয়েছে।',
                  icon: Icons.inventory_2_rounded,
                  color: const Color(0xFFEA580C),
                  createdAt: DateTime.now(),
                  target: AlertRouteTarget.inventory,
                ),
                isNewEvent: true,
                showPhoneNotif: true,
              );
            }
          }, onError: (_) {}),
    );
  }

  void notifyWeatherAlert({
    required String conditionText,
    required double tempC,
  }) {
    final lower = conditionText.toLowerCase();
    final isAlert =
        lower.contains('rain') ||
        lower.contains('storm') ||
        lower.contains('thunder') ||
        lower.contains('বৃষ্টি') ||
        lower.contains('ঝড়');
    if (!isAlert) return;

    final now = DateTime.now();
    final id = 'weather_${now.year}_${now.month}_${now.day}_$conditionText';
    _pushAlert(
      AppAlertItem(
        id: id,
        title: 'আবহাওয়া সতর্কতা',
        body: '$conditionText (${tempC.round()}°C)। সতর্ক থাকুন।',
        icon: Icons.thunderstorm_rounded,
        color: const Color(0xFF0284C7),
        createdAt: now,
        target: AlertRouteTarget.weather,
      ),
      isNewEvent: true,
      showPhoneNotif: true,
    );
  }

  Future<void> showPhoneNotification({
    required String title,
    required String body,
    AlertRouteTarget target = AlertRouteTarget.home,
  }) async {
    if (kIsWeb || !_isInitialized) return;

    const androidDetails = AndroidNotificationDetails(
      _channelId,
      'KrishiBondhu Updates',
      channelDescription:
          'দুর্যোগ সতর্কতা, বাজারদর, কৃষি টিপস, নিয়োগ নিউজ, রিমাইন্ডার ও মজুদ আপডেট',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );

    await _localNotifications.show(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(android: androidDetails),
      payload: target.payload,
    );
  }

  void cancelSubscriptions() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
  }
}
