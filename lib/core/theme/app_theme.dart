import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      primaryColor: AppColors.primaryGreen,
      // Using scaffoldBg (White) defined in app_colors.dart
      scaffoldBackgroundColor: AppColors.scaffoldBg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primaryGreen,
        primary: AppColors.primaryGreen,
        secondary: AppColors.lightGreen,
        surface: AppColors.scaffoldBg,
      ),
      // Top AppBar styling with Green & White theme
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: AppColors.scaffoldBg,
        elevation: 0,
        centerTitle: true,
      ),
      // Navigation Drawer styling
      drawerTheme: const DrawerThemeData(
        backgroundColor: AppColors.scaffoldBg,
        surfaceTintColor: AppColors.scaffoldBg,
      ),
      // Default Card styling across the app (Flutter 3.22+ compatible)
      cardTheme: CardThemeData(
        color: AppColors.scaffoldBg,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
