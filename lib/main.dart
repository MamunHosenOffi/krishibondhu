import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/services/notification_service.dart';
import 'core/services/weather_service.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'features/admin_panel/views/sub_admin_application_sheet.dart';
import 'features/ai_disease_detection/views/ai_disease_detection_screen.dart';
import 'features/analytics/views/farmer_analytics_screen.dart';
import 'features/authentication/models/user_model.dart';
import 'features/authentication/views/splash_screen.dart';
import 'features/crop_disease/views/crop_disease_screen.dart';
import 'features/crop_management/views/crop_management_screen.dart';
import 'features/crop_recommendation/views/crop_recommendation_screen.dart';
import 'features/disaster_alert/views/disaster_alert_screen.dart';
import 'features/expense_calculator/views/expense_calculator_screen.dart';
import 'features/fertilizer_irrigation/views/fertilizer_irrigation_screen.dart';
import 'features/home/views/home_screen.dart';
import 'features/inventory/views/inventory_screen.dart';
import 'features/knowledge_hub/views/knowledge_hub_sheet.dart';
import 'features/market_price/views/market_price_screen.dart';
import 'features/specialist_contact/views/specialist_contact_screen.dart';
import 'features/task_reminder/views/task_reminder_screen.dart';
import 'features/weather/views/weather_screen.dart';
import 'shared/components/app_drawer.dart';

const FirebaseOptions _webFirebaseOptions = FirebaseOptions(
  apiKey: 'AIzaSyCQj5f5-F4tDatiXxedjypHN9ATCiKcBUE',
  authDomain: 'krishibondhu-58b1e.firebaseapp.com',
  projectId: 'krishibondhu-58b1e',
  storageBucket: 'krishibondhu-58b1e.firebasestorage.app',
  messagingSenderId: '591632438146',
  appId: '1:591632438146:web:8b6bf956ac2917bbb2b59b',
  measurementId: 'G-2HK0GHPGW6',
);

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      if (kIsWeb) {
        await Firebase.initializeApp(options: _webFirebaseOptions);
      } else {
        await Firebase.initializeApp();
      }
    }
  } catch (_) {}
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await dotenv.load(fileName: '.env');
  } catch (e) {
    debugPrint('dotenv error: $e');
  }

  try {
    if (kIsWeb) {
      await Firebase.initializeApp(options: _webFirebaseOptions);
    } else {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(
        _firebaseMessagingBackgroundHandler,
      );
    }

    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );

    if (!kIsWeb) {
      final initialMessage = await FirebaseMessaging.instance
          .getInitialMessage()
          .timeout(const Duration(seconds: 3), onTimeout: () => null);
      final route = initialMessage?.data['route']?.toString();
      NotificationService().setInitialLaunchRoute(route);
    }
  } catch (e) {
    debugPrint('Firebase startup error: $e');
  }

  bool initialIsBangla = true;
  try {
    final prefs = await SharedPreferences.getInstance();
    initialIsBangla = prefs.getBool('is_bangla_lang') ?? true;
  } catch (e) {
    debugPrint('SharedPreferences error: $e');
  }

  runApp(KrishiBondhuApp(initialIsBangla: initialIsBangla));
}

class KrishiBondhuApp extends StatefulWidget {
  final bool initialIsBangla;
  const KrishiBondhuApp({super.key, this.initialIsBangla = true});

  @override
  State<KrishiBondhuApp> createState() => _KrishiBondhuAppState();
}

class _KrishiBondhuAppState extends State<KrishiBondhuApp> {
  late final ValueNotifier<bool> _isBanglaNotifier;

  @override
  void initState() {
    super.initState();
    _isBanglaNotifier = ValueNotifier<bool>(widget.initialIsBangla)
      ..addListener(_persistLanguage);
  }

  Future<void> _persistLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_bangla_lang', _isBanglaNotifier.value);
  }

  @override
  void dispose() {
    _isBanglaNotifier.removeListener(_persistLanguage);
    _isBanglaNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KrishiBondhu',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      shortcuts: <ShortcutActivator, Intent>{
        ...WidgetsApp.defaultShortcuts,
        const SingleActivator(LogicalKeyboardKey.escape): const DismissIntent(),
      },
      initialRoute: '/',
      routes: {'/': (_) => SplashScreen(isBanglaNotifier: _isBanglaNotifier)},
      onUnknownRoute: (_) => MaterialPageRoute(
        settings: const RouteSettings(name: '/'),
        builder: (_) => SplashScreen(isBanglaNotifier: _isBanglaNotifier),
      ),
    );
  }
}

class HomeDashboardScreen extends StatefulWidget {
  final ValueNotifier<bool> isBanglaNotifier;
  final UserModel user;

  const HomeDashboardScreen({
    super.key,
    required this.isBanglaNotifier,
    required this.user,
  });

  @override
  State<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends State<HomeDashboardScreen> {
  static const MethodChannel _routeChannel = MethodChannel(
    'krishibondhu/notification_route',
  );

  static const Map<String, double> _landFactors = {
    'Decimal': 1.0,
    'Katha': 1.65,
    'Bigha': 33.0,
    'Acre': 100.0,
    'Hectare': 247.105,
  };

  int _selectedFeatureIndex = 0;
  bool _consumedLaunchRoute = false;

  WeatherData? _weather;
  bool _isWeatherLoading = false;
  Timer? _weatherTimer;

  @override
  void initState() {
    super.initState();
    unawaited(_initNotificationsSafe());
    unawaited(_loadWeather());
    _weatherTimer = Timer.periodic(
      const Duration(minutes: 15),
      (_) => unawaited(_loadWeather()),
    );
  }

  Future<void> _initNotificationsSafe() async {
    try {
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        _routeChannel.setMethodCallHandler((call) async {
          if (call.method == 'onNotificationRoute') {
            final raw = call.arguments?.toString();
            if (raw != null && raw.isNotEmpty) {
              _navigateByAlertTarget(AlertRouteTarget.fromPayload(raw));
            }
          }
        });

        final nativeRoute = await _routeChannel.invokeMethod<String>(
          'getInitialRoute',
        );
        NotificationService().setInitialLaunchRoute(nativeRoute);
      }

      await NotificationService().initAndRequestPermission(
        widget.user.uid,
        userZilla: widget.user.zilla,
        onTapRoute: _navigateByAlertTarget,
      );

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _consumedLaunchRoute) return;
        _consumedLaunchRoute = true;
        NotificationService().consumePendingLaunchTarget();
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      _routeChannel.setMethodCallHandler(null);
    }
    _weatherTimer?.cancel();
    NotificationService().cancelSubscriptions();
    super.dispose();
  }

  Future<void> _loadWeather() async {
    if (!mounted) return;
    setState(() => _isWeatherLoading = true);
    try {
      final data = await WeatherService.fetchWeather(
        zilla: widget.user.zilla,
        upazila: widget.user.upazila,
      );
      if (!mounted) return;
      setState(() {
        if (data != null) _weather = data;
        _isWeatherLoading = false;
      });
      if (data != null) {
        NotificationService().notifyWeatherAlert(
          conditionText: data.conditionLabel(widget.isBanglaNotifier.value),
          tempC: data.currentTemp,
        );
      }
    } catch (_) {
      if (mounted) setState(() => _isWeatherLoading = false);
    }
  }

  void _showLandCalculatorDialog(bool isBn) {
    final inputCtrl = TextEditingController();
    String selectedUnit = 'Decimal';
    double inDecimal = 0;

    showDialog<void>(
      context: context,
      routeSettings: const RouteSettings(name: '/land-calculator'),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          void calculate(String val) {
            final n = double.tryParse(val.trim()) ?? 0;
            setLocal(() => inDecimal = n * (_landFactors[selectedUnit] ?? 1.0));
          }

          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: Row(
              children: [
                const Icon(Icons.calculate, color: AppColors.primaryGreen),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isBn ? 'জমির হিসাব ক্যালকুলেটর' : 'Land Area Calculator',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryGreen,
                    ),
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: inputCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textInputAction: TextInputAction.done,
                    onSubmitted: calculate,
                    onChanged: calculate,
                    decoration: InputDecoration(
                      labelText: isBn ? 'জমির পরিমাণ লিখুন' : 'Enter value',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: selectedUnit,
                    decoration: InputDecoration(
                      labelText: isBn ? 'একক নির্বাচন করুন' : 'Select Unit',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 'Decimal',
                        child: Text(isBn ? 'শতাংশ' : 'Decimal'),
                      ),
                      DropdownMenuItem(
                        value: 'Katha',
                        child: Text(isBn ? 'কাঠা' : 'Katha'),
                      ),
                      DropdownMenuItem(
                        value: 'Bigha',
                        child: Text(isBn ? 'বিঘা' : 'Bigha'),
                      ),
                      DropdownMenuItem(
                        value: 'Acre',
                        child: Text(isBn ? 'একর' : 'Acre'),
                      ),
                      DropdownMenuItem(
                        value: 'Hectare',
                        child: Text(isBn ? 'হেক্টর' : 'Hectare'),
                      ),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        selectedUnit = val;
                        calculate(inputCtrl.text);
                      }
                    },
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.green.shade200),
                    ),
                    child: Column(
                      children: [
                        _calcRow(
                          isBn ? 'শতাংশ' : 'Decimal',
                          inDecimal.toStringAsFixed(2),
                        ),
                        _calcRow(
                          isBn ? 'কাঠা' : 'Katha',
                          (inDecimal / 1.65).toStringAsFixed(2),
                        ),
                        _calcRow(
                          isBn ? 'বিঘা' : 'Bigha',
                          (inDecimal / 33.0).toStringAsFixed(2),
                        ),
                        _calcRow(
                          isBn ? 'একর' : 'Acre',
                          (inDecimal / 100.0).toStringAsFixed(3),
                        ),
                        _calcRow(
                          isBn ? 'হেক্টর' : 'Hectare',
                          (inDecimal / 247.105).toStringAsFixed(3),
                        ),
                        _calcRow(
                          isBn ? 'বর্গফুট' : 'Sq. ft',
                          (inDecimal * 435.6).toStringAsFixed(1),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(isBn ? 'বন্ধ করুন' : 'Close'),
              ),
            ],
          );
        },
      ),
    ).then((_) => inputCtrl.dispose());
  }

  Widget _calcRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13)),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryGreen,
            ),
          ),
        ],
      ),
    );
  }

  void _navigateToFeature(int index) {
    final routes = <int, (String, Widget)>{
      1: (
        '/crop-management',
        CropManagementScreen(
          isBanglaNotifier: widget.isBanglaNotifier,
          user: widget.user,
        ),
      ),
      2: (
        '/weather',
        WeatherScreen(
          isBanglaNotifier: widget.isBanglaNotifier,
          user: widget.user,
          initialWeather: _weather,
        ),
      ),
      3: (
        '/fertilizer-irrigation',
        FertilizerIrrigationScreen(
          isBanglaNotifier: widget.isBanglaNotifier,
          user: widget.user,
        ),
      ),
      4: (
        '/market-price',
        MarketPriceScreen(
          isBanglaNotifier: widget.isBanglaNotifier,
          user: widget.user,
        ),
      ),
      5: (
        '/ai-disease-detection',
        AiDiseaseDetectionScreen(
          isBanglaNotifier: widget.isBanglaNotifier,
          user: widget.user,
        ),
      ),
      6: (
        '/disaster-alert',
        DisasterAlertScreen(
          isBanglaNotifier: widget.isBanglaNotifier,
          user: widget.user,
        ),
      ),
      7: (
        '/expense-calculator',
        ExpenseCalculatorScreen(
          isBanglaNotifier: widget.isBanglaNotifier,
          user: widget.user,
        ),
      ),
      8: (
        '/task-reminder',
        TaskReminderScreen(
          isBanglaNotifier: widget.isBanglaNotifier,
          user: widget.user,
        ),
      ),
      9: (
        '/inventory',
        InventoryScreen(
          isBanglaNotifier: widget.isBanglaNotifier,
          user: widget.user,
        ),
      ),
      10: (
        '/specialist-contact',
        SpecialistContactScreen(
          isBanglaNotifier: widget.isBanglaNotifier,
          user: widget.user,
        ),
      ),
      11: (
        '/crop-disease',
        CropDiseaseScreen(isBanglaNotifier: widget.isBanglaNotifier),
      ),
      12: (
        '/crop-recommendation',
        CropRecommendationScreen(
          isBanglaNotifier: widget.isBanglaNotifier,
          user: widget.user,
        ),
      ),
      13: (
        '/analytics',
        FarmerAnalyticsScreen(
          isBanglaNotifier: widget.isBanglaNotifier,
          user: widget.user,
        ),
      ),
    };

    final target = routes[index];
    if (target != null) {
      Navigator.of(context)
          .push(
            MaterialPageRoute(
              settings: RouteSettings(name: target.$1),
              builder: (_) => target.$2,
            ),
          )
          .then((_) {
            if (mounted) {
              setState(() => _selectedFeatureIndex = 0);
            }
          });
      return;
    }

    setState(() => _selectedFeatureIndex = index);
  }

  void _navigateByAlertTarget(AlertRouteTarget target) {
    if (!mounted) return;
    switch (target) {
      case AlertRouteTarget.disaster:
        _navigateToFeature(6);
      case AlertRouteTarget.market:
        _navigateToFeature(4);
      case AlertRouteTarget.reminder:
        _navigateToFeature(8);
      case AlertRouteTarget.inventory:
        _navigateToFeature(9);
      case AlertRouteTarget.weather:
        _navigateToFeature(2);
      case AlertRouteTarget.tips:
        KnowledgeHubSheet.show(
          context,
          isBanglaNotifier: widget.isBanglaNotifier,
          isAdmin: widget.user.isAdmin,
        );
      case AlertRouteTarget.home:
        setState(() => _selectedFeatureIndex = 0);
    }
  }

  void _showNotificationsSheet(bool isBn) {
    NotificationService().markAllRead();
    SubAdminNewsInboxSheet.show(
      context,
      isBangla: isBn,
      user: widget.user,
      onSelectTarget: _navigateByAlertTarget,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: widget.isBanglaNotifier,
      builder: (context, isBn, _) {
        return Scaffold(
          backgroundColor: const Color(0xFFF5F8F6),
          drawer: AppDrawer(
            isBanglaNotifier: widget.isBanglaNotifier,
            user: widget.user,
            selectedIndex: _selectedFeatureIndex,
            onSelectFeature: _navigateToFeature,
          ),
          body: HomeScreen(
            isBanglaNotifier: widget.isBanglaNotifier,
            user: widget.user,
            weather: _weather,
            isWeatherLoading: _isWeatherLoading,
            onRefreshWeather: () => unawaited(_loadWeather()),
            onOpenLandCalculator: () => _showLandCalculatorDialog(isBn),
            onOpenNotifications: () => _showNotificationsSheet(isBn),
            onOpenKnowledgeHub: () => KnowledgeHubSheet.show(
              context,
              isBanglaNotifier: widget.isBanglaNotifier,
              isAdmin: widget.user.isAdmin,
            ),
            onNavigate: _navigateToFeature,
          ),
        );
      },
    );
  }
}
