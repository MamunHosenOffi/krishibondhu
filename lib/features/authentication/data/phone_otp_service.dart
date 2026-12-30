import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class PhoneOtpService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  static String normalizeBdPhoneDigits(String rawPhone) {
    const banglaDigits = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
    var s = rawPhone.trim();
    for (var i = 0; i < 10; i++) {
      s = s.replaceAll(banglaDigits[i], i.toString());
    }
    var digits = s.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('8801') && digits.length == 13) {
      digits = digits.substring(2);
    }
    return digits;
  }

  String formatBdPhone(String rawPhone) {
    final digits = normalizeBdPhoneDigits(rawPhone);
    if (digits.length == 11 && digits.startsWith('01')) {
      return '+88$digits';
    }
    return rawPhone.trim();
  }

  static bool isValidBdPhone(String rawPhone) {
    final digits = normalizeBdPhoneDigits(rawPhone);
    return digits.length == 11 && digits.startsWith('01');
  }

  static bool isRegionOrQuotaError({String? code, String? message}) {
    final c = (code ?? '').toLowerCase();
    final m = (message ?? '').toLowerCase();
    return c == 'quota-exceeded' ||
        c == 'too-many-requests' ||
        c == 'app-not-authorized' ||
        c == 'web-context-cancelled' ||
        m.contains('region') ||
        m.contains('sms unable to be sent') ||
        m.contains('quota') ||
        m.contains('billing') ||
        m.contains('too-many-requests');
  }

  Future<void> sendOtp({
    required String rawPhone,
    required void Function(String verificationId, int? resendToken) onCodeSent,
    required void Function(String errorMessage, {bool isRegionOrQuota}) onError,
    required void Function(PhoneAuthCredential credential) onAutoVerified,
    Duration timeout = const Duration(seconds: 60),
  }) async {
    if (!isValidBdPhone(rawPhone)) {
      onError(
        'সঠিক ১১ সংখ্যার বাংলাদেশি মোবাইল নম্বর দিন (01XXXXXXXXX)।',
        isRegionOrQuota: false,
      );
      return;
    }

    final phoneNumber = formatBdPhone(rawPhone);

    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        timeout: timeout,
        verificationCompleted: (PhoneAuthCredential credential) async {
          onAutoVerified(credential);
        },
        verificationFailed: (FirebaseAuthException e) {
          final rawMsg =
              e.message ?? 'OTP পাঠাতে সমস্যা হয়েছে। আবার চেষ্টা করুন।';
          onError(
            rawMsg,
            isRegionOrQuota: isRegionOrQuotaError(
              code: e.code,
              message: rawMsg,
            ),
          );
        },
        codeSent: (String verificationId, int? resendToken) {
          onCodeSent(verificationId, resendToken);
        },
        codeAutoRetrievalTimeout: (String verificationId) {},
      );
    } on FirebaseAuthException catch (e) {
      final rawMsg = e.message ?? 'OTP পাঠাতে সমস্যা হয়েছে। আবার চেষ্টা করুন।';
      onError(
        rawMsg,
        isRegionOrQuota: isRegionOrQuotaError(code: e.code, message: rawMsg),
      );
    } catch (e) {
      final msg = kIsWeb
          ? 'ওয়েবে SMS OTP পাঠানো যায়নি। ইমেইল রিসেট লিংক ব্যবহার করুন।'
          : e.toString().replaceAll('Exception: ', '');
      onError(
        msg,
        isRegionOrQuota: isRegionOrQuotaError(message: msg) || kIsWeb,
      );
    }
  }

  Future<UserCredential> verifyOtp({
    required String verificationId,
    required String smsCode,
  }) async {
    final cleanCode = smsCode.trim();
    if (verificationId.isEmpty || cleanCode.length < 6) {
      throw FirebaseAuthException(
        code: 'invalid-verification-code',
        message: 'সঠিক ৬ সংখ্যার OTP কোড দিন।',
      );
    }

    final credential = PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: cleanCode,
    );
    return _auth.signInWithCredential(credential);
  }

  Future<void> updatePassword(String newPassword) async {
    final cleanPass = newPassword.trim();
    if (cleanPass.length < 8) {
      throw Exception('নতুন পাসওয়ার্ড কমপক্ষে ৮ অক্ষরের হতে হবে।');
    }

    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User is not signed in.');
    }

    try {
      await user.updatePassword(cleanPass);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        throw Exception(
          'নিরাপত্তার জন্য আবার OTP যাচাই করে পাসওয়ার্ড সেট করুন।',
        );
      }
      throw Exception(e.message ?? 'পাসওয়ার্ড আপডেট করা যায়নি।');
    }
  }
}
