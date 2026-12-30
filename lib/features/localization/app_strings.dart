import 'package:flutter/foundation.dart';

class AppStrings {
  final bool isBangla;

  const AppStrings({required this.isBangla});

  /// Helper: সহজেই বাংলা বা ইংরেজি টেক্সট বেছে নেওয়ার জন্য
  String tr(String bn, String en) => isBangla ? bn : en;

  /// অ্যাপ ও সাধারণ বাটন/লেবেল
  String get appName => tr('কৃষিবন্ধু', 'KrishiBondhu');
  String get login => tr('লগইন', 'Login');
  String get register => tr('রেজিস্টার', 'Register');
  String get logout => tr('লগআউট', 'Logout');
  String get save => tr('সেভ করুন', 'Save');
  String get cancel => tr('বাতিল', 'Cancel');
  String get submit => tr('জমা দিন', 'Submit');
  String get retry => tr('আবার চেষ্টা করুন', 'Retry');
  String get loading => tr('লোড হচ্ছে...', 'Loading...');
  String get close => tr('বন্ধ করুন', 'Close');
  String get search => tr('খুঁজুন...', 'Search...');
  String get noData => tr('কোনো তথ্য পাওয়া যায়নি।', 'No data found.');

  /// ড্যাশবোর্ড ও মেনু
  String get home => tr('হোম', 'Home');
  String get profile => tr('প্রোফাইল', 'Profile');
  String get settings => tr('সেটিংস', 'Settings');
  String get notifications => tr('নোটিফিকেশন', 'Notifications');
  String get knowledgeHub => tr('কৃষি তথ্য ভাণ্ডার', 'Knowledge Hub');
  String get agriTips => tr('কৃষি পরামর্শ ও টিপস', 'Agri Tips & Advice');
  String get diseaseDetection => tr('রোগ নির্ণয়', 'Disease Detection');
  String get marketPrice => tr('বাজার দর', 'Market Price');
  String get weather => tr('আবহাওয়া', 'Weather');
  String get adminPanel => tr('অ্যাডমিন প্যানেল', 'Admin Panel');
}

/// ValueListenable bool থেকে সহজে AppStrings পাওয়ার এক্সটেনশন
extension AppStringsExt on ValueListenable<bool> {
  AppStrings get str => AppStrings(isBangla: value);
}
