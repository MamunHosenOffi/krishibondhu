import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../main.dart';
import '../../admin_panel/views/admin_dashboard_screen.dart';
import '../data/auth_repository.dart';
import '../models/user_model.dart';
import 'login_screen.dart';

class SplashScreen extends StatefulWidget {
  final ValueNotifier<bool> isBanglaNotifier;

  const SplashScreen({super.key, required this.isBanglaNotifier});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final AuthRepository _authRepository = AuthRepository();

  @override
  void initState() {
    super.initState();
    _checkAuthAndNavigate();
  }

  Future<void> _checkAuthAndNavigate() async {
    final results = await Future.wait([
      Future.delayed(const Duration(seconds: 2)),
      _authRepository.getCurrentUserData(),
    ]);

    if (!mounted) return;

    final UserModel? loggedInUser = results[1] as UserModel?;

    if (loggedInUser != null) {
      final bool goToAdmin =
          loggedInUser.isAdmin && loggedInUser.role == 'Admin';
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => goToAdmin
              ? AdminDashboardScreen(
                  isBanglaNotifier: widget.isBanglaNotifier,
                  user: loggedInUser,
                )
              : HomeDashboardScreen(
                  isBanglaNotifier: widget.isBanglaNotifier,
                  user: loggedInUser,
                ),
        ),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) =>
              LoginScreen(isBanglaNotifier: widget.isBanglaNotifier),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isBn = widget.isBanglaNotifier.value;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF1B5E20), // Deep Forest Green
              Color(0xFF2E7D32), // Fresh Agri Green
              Color(0xFF388E3C), // Soft Leaf Green
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 140,
                  height: 140,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.22),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      'assets/images/app_logo.png',
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return const Icon(
                          Icons.eco,
                          size: 64,
                          color: AppColors.primaryGreen,
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  isBn ? 'কৃষিবন্ধু' : 'KrishiBondhu',
                  style: const TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  isBn
                      ? 'স্মার্ট কৃষি, সমৃদ্ধ কৃষক'
                      : 'Smart Farming, Prosperous Farmers',
                  style: const TextStyle(
                    fontSize: 15,
                    color: Colors.white70,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 44),
                const CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.5,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
