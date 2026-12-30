import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../../core/constants/bd_locations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../main.dart';
import '../../admin_panel/views/admin_dashboard_screen.dart';
import '../data/auth_repository.dart';
import '../data/phone_otp_service.dart';
import '../models/user_model.dart';

class LoginScreen extends StatefulWidget {
  final ValueNotifier<bool> isBanglaNotifier;

  const LoginScreen({super.key, required this.isBanglaNotifier});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const int _maxFailedAttempts = 4;

  final AuthRepository _authRepository = AuthRepository();
  final PhoneOtpService _phoneOtpService = PhoneOtpService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  bool _isLoginMode = true;
  bool _isLoading = false;
  bool _obscurePassword = true;
  final _formKey = GlobalKey<FormState>();

  String _selectedZilla = 'Mymensingh';
  String _selectedUpazila = 'Mymensingh Sadar';

  int _localFailedAttempts = 0;
  DateTime? _cooldownUntil;
  int _remainingCooldownSec = 0;
  Timer? _cooldownTimer;
  String? _cachedIp;
  String? _cachedDevice;

  static const _securityQuestions = [
    {
      'bn': 'আপনার প্রিয় ফসলের নাম কী?',
      'en': 'What is the name of your favorite crop?',
    },
    {
      'bn': 'আপনার প্রথম স্কুলের নাম কী?',
      'en': 'What is the name of your first school?',
    },
    {
      'bn': 'আপনার জন্ম গ্রামের নাম কী?',
      'en': 'What is the name of your birth village?',
    },
    {'bn': 'আপনার প্রিয় রঙ কী?', 'en': 'What is your favorite color?'},
  ];

  String _selectedSecurityQuestionBn = 'আপনার প্রিয় ফসলের নাম কী?';

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _identifierController = TextEditingController();
  final TextEditingController _unionController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _securityAnswerController =
      TextEditingController();

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _nameController.dispose();
    _phoneController.dispose();
    _identifierController.dispose();
    _unionController.dispose();
    _passwordController.dispose();
    _securityAnswerController.dispose();
    super.dispose();
  }

  void _clearCooldown() {
    _cooldownTimer?.cancel();
    _cooldownTimer = null;
    _cooldownUntil = null;
    _remainingCooldownSec = 0;
    _localFailedAttempts = 0;
  }

  void _startCooldownTimer(DateTime until) {
    _cooldownTimer?.cancel();
    _cooldownUntil = until;
    final diff = until.difference(DateTime.now()).inSeconds;
    _remainingCooldownSec = diff > 0 ? diff : 0;
    if (_remainingCooldownSec <= 0) {
      _cooldownUntil = null;
      return;
    }

    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final left = _cooldownUntil!.difference(DateTime.now()).inSeconds;
      if (left <= 0) {
        timer.cancel();
        setState(() {
          _remainingCooldownSec = 0;
          _cooldownUntil = null;
        });
      } else {
        setState(() => _remainingCooldownSec = left);
      }
    });
  }

  int _backoffSecondsForAttempt(int attempts) {
    if (attempts <= 1) return 5;
    if (attempts == 2) return 15;
    if (attempts == 3) return 30;
    return 60;
  }

  Future<String> _fetchClientIp() async {
    if (_cachedIp != null && _cachedIp!.isNotEmpty) return _cachedIp!;
    try {
      final res = await http
          .get(Uri.parse('https://api.ipify.org?format=json'))
          .timeout(const Duration(seconds: 3));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map && decoded['ip'] != null) {
          _cachedIp = decoded['ip'].toString().trim();
          return _cachedIp!;
        }
      }
    } catch (_) {}
    return 'unknown';
  }

  Future<String> _getDeviceInfoLabel() async {
    if (_cachedDevice != null && _cachedDevice!.isNotEmpty) {
      return _cachedDevice!;
    }
    try {
      final deviceInfo = DeviceInfoPlugin();
      if (kIsWeb) {
        final web = await deviceInfo.webBrowserInfo;
        final browser = web.browserName.name;
        final platform = (web.platform ?? '').trim();
        _cachedDevice = platform.isNotEmpty
            ? 'Web ($browser - $platform)'
            : 'Web ($browser)';
        return _cachedDevice!;
      }
      if (defaultTargetPlatform == TargetPlatform.android) {
        final android = await deviceInfo.androidInfo;
        _cachedDevice = 'Android (${android.brand} ${android.model})';
        return _cachedDevice!;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final ios = await deviceInfo.iosInfo;
        _cachedDevice = 'iOS (${ios.name} ${ios.model})';
        return _cachedDevice!;
      }
    } catch (_) {}
    _cachedDevice = kIsWeb ? 'Web Browser' : 'Mobile Device';
    return _cachedDevice!;
  }

  void _handleFailedAttempt({
    required bool isBn,
    required String errorMessage,
  }) {
    _localFailedAttempts += 1;
    final backoffSec = _backoffSecondsForAttempt(_localFailedAttempts);
    final until = DateTime.now().add(Duration(seconds: backoffSec));
    _startCooldownTimer(until);

    if (mounted) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isBn
                ? '$errorMessage ($backoffSec সেকেন্ড পর আবার চেষ্টা করুন — $_localFailedAttempts/$_maxFailedAttempts)'
                : '$errorMessage (Retry in ${backoffSec}s — $_localFailedAttempts/$_maxFailedAttempts)',
          ),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  Future<void> _showForgotPasswordDialog(bool isBn) async {
    final inputController = TextEditingController(
      text: _identifierController.text.trim(),
    );
    final emailFallbackController = TextEditingController();
    final otpController = TextEditingController();
    final newPasswordController = TextEditingController();

    int step = 0;
    bool dialogLoading = false;
    bool obscureNewPass = true;
    bool showEmailFallback = false;
    String? errorMsg;
    String? verificationId;

    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        routeSettings: const RouteSettings(name: '/forgot-password'),
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> sendEmailReset(String targetEmail) async {
              final cleanEmail = targetEmail.trim().toLowerCase();
              if (!cleanEmail.contains('@')) {
                setDialogState(() {
                  errorMsg = isBn
                      ? 'সঠিক ইমেইল ঠিকানা লিখুন।'
                      : 'Enter a valid email address.';
                });
                return;
              }

              final messenger = ScaffoldMessenger.of(this.context);
              setDialogState(() {
                dialogLoading = true;
                errorMsg = null;
              });
              try {
                await _authRepository.sendEmailResetLink(cleanEmail);
                if (!dialogContext.mounted) return;
                Navigator.pop(dialogContext);
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      isBn
                          ? '$cleanEmail-এ পাসওয়ার্ড রিসেট লিংক পাঠানো হয়েছে!'
                          : 'Password reset link sent to $cleanEmail!',
                    ),
                    backgroundColor: AppColors.primaryGreen,
                  ),
                );
              } catch (e) {
                if (!dialogContext.mounted) return;
                setDialogState(() {
                  dialogLoading = false;
                  errorMsg = e.toString().replaceAll('Exception: ', '');
                });
              }
            }

            Future<void> handleStep0() async {
              if (dialogLoading) return;
              final raw = inputController.text.trim();
              if (raw.isEmpty) {
                setDialogState(() {
                  errorMsg = isBn
                      ? 'মোবাইল নম্বর বা ইমেইল লিখুন।'
                      : 'Enter mobile number or email.';
                });
                return;
              }

              if (raw.contains('@')) {
                await sendEmailReset(raw);
                return;
              }

              setDialogState(() {
                dialogLoading = true;
                errorMsg = null;
              });

              try {
                final profile = await _authRepository.fetchRecoveryProfile(raw);
                if (profile['hasRealEmail'] == true) {
                  emailFallbackController.text = (profile['email'] ?? '')
                      .toString();
                }
              } catch (_) {}

              await _phoneOtpService.sendOtp(
                rawPhone: raw,
                onCodeSent: (vId, _) {
                  if (!dialogContext.mounted) return;
                  setDialogState(() {
                    verificationId = vId;
                    dialogLoading = false;
                    step = 1;
                  });
                },
                onError: (msg, {bool isRegionOrQuota = false}) {
                  if (!dialogContext.mounted) return;
                  setDialogState(() {
                    dialogLoading = false;
                    showEmailFallback = isRegionOrQuota || showEmailFallback;
                    errorMsg = isRegionOrQuota
                        ? (isBn
                              ? 'এই মুহূর্তে SMS OTP পাঠানো যাচ্ছে না। নিচের ইমেইল রিসেট লিংক ব্যবহার করুন।'
                              : 'SMS OTP is unavailable in this region right now. Use the email reset link below.')
                        : msg;
                  });
                },
                onAutoVerified: (credential) async {
                  try {
                    await FirebaseAuth.instance.signInWithCredential(
                      credential,
                    );
                    if (!dialogContext.mounted) return;
                    setDialogState(() {
                      dialogLoading = false;
                      step = 2;
                    });
                  } catch (e) {
                    if (!dialogContext.mounted) return;
                    setDialogState(() {
                      dialogLoading = false;
                      errorMsg = e.toString();
                    });
                  }
                },
              );
            }

            Future<void> handleStep1() async {
              if (dialogLoading) return;
              final code = otpController.text.trim();
              if (code.length < 6 || verificationId == null) {
                setDialogState(() {
                  errorMsg = isBn
                      ? 'সঠিক ৬ সংখ্যার OTP কোড দিন।'
                      : 'Enter valid 6-digit OTP.';
                });
                return;
              }

              setDialogState(() {
                dialogLoading = true;
                errorMsg = null;
              });

              try {
                await _phoneOtpService.verifyOtp(
                  verificationId: verificationId!,
                  smsCode: code,
                );
                if (!dialogContext.mounted) return;
                setDialogState(() {
                  dialogLoading = false;
                  step = 2;
                });
              } catch (e) {
                if (!dialogContext.mounted) return;
                setDialogState(() {
                  dialogLoading = false;
                  errorMsg = isBn
                      ? 'ভুল OTP কোড। আবার চেষ্টা করুন।'
                      : 'Invalid OTP code. Please try again.';
                });
              }
            }

            Future<void> handleStep2() async {
              if (dialogLoading) return;
              final newPass = newPasswordController.text.trim();
              if (newPass.length < 8) {
                setDialogState(() {
                  errorMsg = isBn
                      ? 'কমপক্ষে ৮ অক্ষরের পাসওয়ার্ড দিন।'
                      : 'Password must be at least 8 characters.';
                });
                return;
              }

              final messenger = ScaffoldMessenger.of(this.context);
              setDialogState(() {
                dialogLoading = true;
                errorMsg = null;
              });

              try {
                await _phoneOtpService.updatePassword(newPass);
                if (!dialogContext.mounted) return;
                Navigator.pop(dialogContext);
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      isBn
                          ? 'পাসওয়ার্ড সফলভাবে পরিবর্তন হয়েছে! নতুন পাসওয়ার্ড দিয়ে লগইন করুন।'
                          : 'Password updated successfully! Login with your new password.',
                    ),
                    backgroundColor: AppColors.primaryGreen,
                  ),
                );
              } catch (e) {
                if (!dialogContext.mounted) return;
                setDialogState(() {
                  dialogLoading = false;
                  errorMsg = e.toString().replaceAll('Exception: ', '');
                });
              }
            }

            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              title: Row(
                children: [
                  const Icon(Icons.lock_reset, color: AppColors.primaryGreen),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isBn ? 'পাসওয়ার্ড রিসেট' : 'Reset Password',
                      style: const TextStyle(
                        color: AppColors.primaryGreen,
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                      ),
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (errorMsg != null) ...[
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.red.shade200),
                        ),
                        child: Text(
                          errorMsg!,
                          style: TextStyle(
                            color: Colors.red.shade800,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (step == 0) ...[
                      Text(
                        isBn
                            ? 'মোবাইল নম্বর (OTP) অথবা ইমেইল (রিসেট লিংক) দিন:'
                            : 'Enter mobile number (OTP) or email (reset link):',
                        style: const TextStyle(fontSize: 13),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: inputController,
                        autofocus: true,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => unawaited(handleStep0()),
                        decoration: InputDecoration(
                          labelText: isBn
                              ? 'মোবাইল নম্বর (01XXXXXXXXX) বা ইমেইল'
                              : 'Mobile Number (01XXXXXXXXX) or Email',
                          prefixIcon: const Icon(Icons.phone_android),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          icon: const Icon(Icons.email_outlined, size: 16),
                          label: Text(
                            isBn
                                ? 'ইমেইল রিসেট লিংক ব্যবহার করুন'
                                : 'Use Email Reset Link Instead',
                            style: const TextStyle(fontSize: 12.5),
                          ),
                          onPressed: dialogLoading
                              ? null
                              : () => setDialogState(
                                  () => showEmailFallback = !showEmailFallback,
                                ),
                        ),
                      ),
                      if (showEmailFallback) ...[
                        const SizedBox(height: 6),
                        TextField(
                          controller: emailFallbackController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: InputDecoration(
                            labelText: isBn
                                ? 'অ্যাকাউন্টের ইমেইল ঠিকানা'
                                : 'Account Email Address',
                            prefixIcon: const Icon(Icons.mark_email_read),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.send, size: 16),
                          label: Text(
                            isBn
                                ? 'ইমেইলে রিসেট লিংক পাঠান'
                                : 'Send Reset Link to Email',
                          ),
                          onPressed: dialogLoading
                              ? null
                              : () => unawaited(
                                  sendEmailReset(emailFallbackController.text),
                                ),
                        ),
                      ],
                    ],
                    if (step == 1) ...[
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.green.shade200),
                        ),
                        child: Text(
                          isBn
                              ? '${inputController.text.trim()} নম্বরে ৬ সংখ্যার OTP পাঠানো হয়েছে।'
                              : 'A 6-digit OTP has been sent to ${inputController.text.trim()}.',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.primaryGreen,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: otpController,
                        autofocus: true,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => unawaited(handleStep1()),
                        maxLength: 6,
                        decoration: InputDecoration(
                          labelText: isBn
                              ? '৬ সংখ্যার OTP কোড লিখুন'
                              : 'Enter 6-digit OTP code',
                          counterText: '',
                          prefixIcon: const Icon(Icons.pin_outlined),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ],
                    if (step == 2) ...[
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.green.shade200),
                        ),
                        child: Text(
                          isBn
                              ? 'OTP যাচাই সফল! এখন নতুন পাসওয়ার্ড দিন।'
                              : 'OTP verified! Set your new password below.',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryGreen,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: newPasswordController,
                        autofocus: true,
                        obscureText: obscureNewPass,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => unawaited(handleStep2()),
                        decoration: InputDecoration(
                          labelText: isBn
                              ? 'নতুন পাসওয়ার্ড (কমপক্ষে ৮ অক্ষর)'
                              : 'New Password (Min 8 chars)',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            icon: Icon(
                              obscureNewPass
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                            ),
                            onPressed: () => setDialogState(
                              () => obscureNewPass = !obscureNewPass,
                            ),
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: dialogLoading
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: Text(isBn ? 'বাতিল' : 'Cancel'),
                ),
                if (step == 0)
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryGreen,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: dialogLoading
                        ? null
                        : () => unawaited(handleStep0()),
                    child: dialogLoading
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(isBn ? 'OTP পাঠান' : 'Send OTP'),
                  ),
                if (step == 1)
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryGreen,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: dialogLoading
                        ? null
                        : () => unawaited(handleStep1()),
                    child: dialogLoading
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(isBn ? 'যাচাই করুন' : 'Verify'),
                  ),
                if (step == 2)
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryGreen,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: dialogLoading
                        ? null
                        : () => unawaited(handleStep2()),
                    child: dialogLoading
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(isBn ? 'পাসওয়ার্ড সেট করুন' : 'Set Password'),
                  ),
              ],
            );
          },
        ),
      );
    } finally {
      inputController.dispose();
      emailFallbackController.dispose();
      otpController.dispose();
      newPasswordController.dispose();
    }
  }

  Future<void> _submitForm() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) return;
    final isBn = widget.isBanglaNotifier.value;

    if (_isLoginMode && _remainingCooldownSec > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isBn
                ? 'অনুগ্রহ করে $_remainingCooldownSec সেকেন্ড পর আবার চেষ্টা করুন।'
                : 'Please wait $_remainingCooldownSec seconds before retrying.',
          ),
          backgroundColor: Colors.orange.shade800,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      UserModel? user;
      if (_isLoginMode) {
        user = await _authRepository.loginUser(
          identifier: _identifierController.text,
          password: _passwordController.text,
        );
      } else {
        user = await _authRepository.registerUser(
          name: _nameController.text,
          phone: _phoneController.text,
          email: _identifierController.text,
          password: _passwordController.text,
          zilla: _selectedZilla,
          upazila: _selectedUpazila,
          union: _unionController.text,
          securityQuestion: _selectedSecurityQuestionBn,
          securityAnswer: _securityAnswerController.text,
        );
      }

      if (!mounted) return;

      if (user != null) {
        _clearCooldown();

        // IP ও Device তথ্য ব্যাকগ্রাউন্ডে সেভ হবে, লগইনকে ধীর করবে না
        unawaited(() async {
          try {
            final bgIp = await _fetchClientIp();
            final bgDevice = await _getDeviceInfoLabel();
            await _firestore.collection('users').doc(user!.uid).set({
              'lastIp': bgIp,
              'lastDevice': bgDevice,
              'lastLoginAt': DateTime.now().toIso8601String(),
              'failedLoginAttempts': 0,
              'isBlocked': false,
              'blockedReason': FieldValue.delete(),
              'blockedAt': FieldValue.delete(),
              'cooldownUntil': FieldValue.delete(),
            }, SetOptions(merge: true));
          } catch (_) {}
        }());

        final bool goToAdmin = user.isAdmin || user.isSuperAdmin;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            settings: RouteSettings(
              name: goToAdmin ? '/admin-dashboard' : '/home',
            ),
            builder: (context) => goToAdmin
                ? AdminDashboardScreen(
                    isBanglaNotifier: widget.isBanglaNotifier,
                    user: user!,
                  )
                : HomeDashboardScreen(
                    isBanglaNotifier: widget.isBanglaNotifier,
                    user: user!,
                  ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      final message = e.toString().replaceAll('Exception: ', '');
      if (_isLoginMode) {
        _handleFailedAttempt(isBn: isBn, errorMessage: message);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: widget.isBanglaNotifier,
      builder: (context, isBn, _) {
        final upazilaList = BdLocations.getUpazilas(_selectedZilla);
        final String validUpazila = upazilaList.contains(_selectedUpazila)
            ? _selectedUpazila
            : (upazilaList.isNotEmpty ? upazilaList.first : '');

        return Scaffold(
          backgroundColor: AppColors.cardOffWhite,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12.0),
                child: ActionChip(
                  avatar: const Icon(
                    Icons.language,
                    size: 18,
                    color: AppColors.primaryGreen,
                  ),
                  label: Text(
                    isBn ? 'English' : 'বাংলা',
                    style: const TextStyle(
                      color: AppColors.primaryGreen,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onPressed: () {
                    widget.isBanglaNotifier.value =
                        !widget.isBanglaNotifier.value;
                  },
                ),
              ),
            ],
          ),
          body: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Card(
                  elevation: 4,
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: Container(
                              width: 84,
                              height: 84,
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.primaryGreen.withValues(
                                    alpha: 0.25,
                                  ),
                                  width: 2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.08),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: ClipOval(
                                child: Image.asset(
                                  'assets/images/app_logo.png',
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) {
                                    return const CircleAvatar(
                                      backgroundColor: AppColors.primaryGreen,
                                      child: Icon(
                                        Icons.eco,
                                        size: 38,
                                        color: Colors.white,
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _isLoginMode
                                ? (isBn
                                      ? 'কৃষিবন্ধু লগইন'
                                      : 'KrishiBondhu Login')
                                : (isBn
                                      ? 'নতুন কৃষক অ্যাকাউন্ট'
                                      : 'Create Farmer Account'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryGreen,
                            ),
                          ),
                          const SizedBox(height: 20),
                          if (_isLoginMode && _remainingCooldownSec > 0) ...[
                            Container(
                              padding: const EdgeInsets.all(10),
                              margin: const EdgeInsets.only(bottom: 14),
                              decoration: BoxDecoration(
                                color: Colors.orange.shade50,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: Colors.orange.shade300,
                                ),
                              ),
                              child: Text(
                                isBn
                                    ? 'সিকিউরিটি লক: $_remainingCooldownSec সেকেন্ড পর আবার চেষ্টা করুন।'
                                    : 'Security cooldown: retry in $_remainingCooldownSec seconds.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.orange.shade900,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                          ],
                          if (!_isLoginMode) ...[
                            TextFormField(
                              controller: _nameController,
                              textInputAction: TextInputAction.next,
                              decoration: InputDecoration(
                                labelText: isBn ? 'পূর্ণ নাম' : 'Full Name',
                                prefixIcon: const Icon(Icons.person),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              validator: (val) => val == null || val.isEmpty
                                  ? (isBn ? 'নাম লিখুন' : 'Required')
                                  : null,
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              textInputAction: TextInputAction.next,
                              decoration: InputDecoration(
                                labelText: isBn
                                    ? 'মোবাইল নম্বর (01XXXXXXXXX)'
                                    : 'Mobile Number (01XXXXXXXXX)',
                                prefixIcon: const Icon(Icons.phone_android),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              validator: (val) {
                                if (val == null || val.trim().isEmpty) {
                                  return isBn
                                      ? 'মোবাইল নম্বর দিন'
                                      : 'Phone number required';
                                }
                                final digits =
                                    PhoneOtpService.normalizeBdPhoneDigits(val);
                                if (digits.length != 11 ||
                                    !digits.startsWith('01')) {
                                  return isBn
                                      ? 'সঠিক ১১ সংখ্যার নম্বর দিন'
                                      : 'Enter valid 11-digit BD number';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            DropdownButtonFormField<String>(
                              initialValue: _selectedZilla,
                              decoration: InputDecoration(
                                labelText: isBn
                                    ? 'জেলা (Zilla)'
                                    : 'District (Zilla)',
                                prefixIcon: const Icon(Icons.map),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              items: BdLocations.zillas.map((z) {
                                return DropdownMenuItem(
                                  value: z,
                                  child: Text(z),
                                );
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() {
                                    _selectedZilla = val;
                                    final list = BdLocations.getUpazilas(val);
                                    _selectedUpazila = list.isNotEmpty
                                        ? list.first
                                        : '';
                                  });
                                }
                              },
                            ),
                            const SizedBox(height: 14),
                            DropdownButtonFormField<String>(
                              initialValue: validUpazila,
                              decoration: InputDecoration(
                                labelText: isBn
                                    ? 'উপজেলা (Upazila)'
                                    : 'Upazila',
                                prefixIcon: const Icon(Icons.location_city),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              items: upazilaList.map((u) {
                                return DropdownMenuItem(
                                  value: u,
                                  child: Text(u),
                                );
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => _selectedUpazila = val);
                                }
                              },
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _unionController,
                              textInputAction: TextInputAction.next,
                              decoration: InputDecoration(
                                labelText: isBn
                                    ? 'ইউনিয়ন / নিকটস্থ বাজার'
                                    : 'Union / Local Bazar',
                                prefixIcon: const Icon(Icons.location_on),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              validator: (val) => val == null || val.isEmpty
                                  ? (isBn ? 'ইউনিয়ন লিখুন' : 'Required')
                                  : null,
                            ),
                            const SizedBox(height: 14),
                            DropdownButtonFormField<String>(
                              initialValue: _selectedSecurityQuestionBn,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: isBn
                                    ? 'নিরাপত্তা প্রশ্ন (পাসওয়ার্ড রিসেটের জন্য)'
                                    : 'Security Question (For Recovery)',
                                prefixIcon: const Icon(Icons.security),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              items: _securityQuestions.map((q) {
                                return DropdownMenuItem(
                                  value: q['bn'],
                                  child: Text(
                                    isBn ? q['bn']! : q['en']!,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                );
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(
                                    () => _selectedSecurityQuestionBn = val,
                                  );
                                }
                              },
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _securityAnswerController,
                              textInputAction: TextInputAction.next,
                              decoration: InputDecoration(
                                labelText: isBn
                                    ? 'নিরাপত্তা প্রশ্নের উত্তর'
                                    : 'Security Answer',
                                prefixIcon: const Icon(Icons.verified_user),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              validator: (val) =>
                                  val == null || val.trim().isEmpty
                                  ? (isBn ? 'উত্তর দিন' : 'Answer required')
                                  : null,
                            ),
                            const SizedBox(height: 14),
                          ],
                          TextFormField(
                            controller: _identifierController,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              labelText: _isLoginMode
                                  ? (isBn
                                        ? 'ইমেইল অথবা মোবাইল নম্বর'
                                        : 'Email or Mobile Number')
                                  : (isBn
                                        ? 'ইমেইল ঠিকানা (ঐচ্ছিক)'
                                        : 'Email Address (Optional)'),
                              prefixIcon: Icon(
                                _isLoginMode
                                    ? Icons.account_circle_outlined
                                    : Icons.email_outlined,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            validator: (val) {
                              if (_isLoginMode) {
                                if (val == null || val.trim().isEmpty) {
                                  return isBn
                                      ? 'ইমেইল বা মোবাইল নম্বর দিন'
                                      : 'Enter email or phone number';
                                }
                              } else {
                                if (val != null &&
                                    val.trim().isNotEmpty &&
                                    !val.contains('@')) {
                                  return isBn
                                      ? 'সঠিক ইমেইল দিন অথবা খালি রাখুন'
                                      : 'Enter valid email or leave blank';
                                }
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => unawaited(_submitForm()),
                            decoration: InputDecoration(
                              labelText: isBn ? 'পাসওয়ার্ড' : 'Password',
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                tooltip: _obscurePassword
                                    ? (isBn
                                          ? 'পাসওয়ার্ড দেখুন'
                                          : 'Show password')
                                    : (isBn
                                          ? 'পাসওয়ার্ড লুকান'
                                          : 'Hide password'),
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _obscurePassword = !_obscurePassword;
                                  });
                                },
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            validator: (val) => val != null && val.length < 8
                                ? (isBn
                                      ? 'কমপক্ষে ৮ অক্ষর দিন'
                                      : 'Min 8 characters')
                                : null,
                          ),
                          if (_isLoginMode)
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: _isLoading
                                    ? null
                                    : () => unawaited(
                                        _showForgotPasswordDialog(isBn),
                                      ),
                                child: Text(
                                  isBn
                                      ? 'পাসওয়ার্ড ভুলে গেছেন? (OTP)'
                                      : 'Forgot Password? (OTP)',
                                  style: const TextStyle(
                                    color: AppColors.primaryGreen,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            )
                          else
                            const SizedBox(height: 22),
                          SizedBox(
                            height: 50,
                            child: ElevatedButton(
                              onPressed:
                                  (_isLoading ||
                                      (_isLoginMode &&
                                          _remainingCooldownSec > 0))
                                  ? null
                                  : () => unawaited(_submitForm()),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryGreen,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: _isLoading
                                  ? const SizedBox(
                                      height: 22,
                                      width: 22,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2.5,
                                      ),
                                    )
                                  : Text(
                                      _isLoginMode
                                          ? (isBn ? 'লগইন করুন' : 'Login')
                                          : (isBn
                                                ? 'রেজিস্টার করুন'
                                                : 'Register'),
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextButton(
                            onPressed: _isLoading
                                ? null
                                : () {
                                    setState(() {
                                      _isLoginMode = !_isLoginMode;
                                      _clearCooldown();
                                    });
                                  },
                            child: Text(
                              _isLoginMode
                                  ? (isBn
                                        ? 'অ্যাকাউন্ট নেই? নতুন তৈরি করুন'
                                        : "Don't have an account? Sign Up")
                                  : (isBn
                                        ? 'ইতিমধ্যে অ্যাকাউন্ট আছে? লগইন করুন'
                                        : 'Already have an account? Login'),
                              style: const TextStyle(
                                color: AppColors.primaryGreen,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
