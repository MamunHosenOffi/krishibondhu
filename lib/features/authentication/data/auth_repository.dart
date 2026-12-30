import 'dart:convert';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import 'phone_otp_service.dart';

typedef UserMap = Map<String, dynamic>;
typedef UserFuture = Future<UserModel?>;
typedef MapFuture = Future<UserMap>;
typedef StringFuture = Future<String>;
typedef VoidFuture = Future<void>;

class AuthRepository {
  static const String _savedUidKey = 'kb_logged_in_uid';
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> _saveSessionUid(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_savedUidKey, uid);
  }

  Future<void> _clearSessionUid() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_savedUidKey);
  }

  Future<void> logUserActivity({
    required String userId,
    required String userName,
    required String actionType,
    required String details,
  }) async {
    try {
      await _firestore.collection('user_activity_logs').add({
        'actorUid': userId,
        'actorName': userName,
        'actorRole': 'Farmer',
        'category': 'USER_ACTION',
        'actionType': actionType,
        'summary': '$userName: $details',
        'timestamp': DateTime.now().toIso8601String(),
      });
    } catch (_) {}
  }

  String _normalizePhone(String input) =>
      PhoneOtpService.normalizeBdPhoneDigits(input);

  bool _isPhoneInput(String input) {
    final normalized = _normalizePhone(input);
    return normalized.length == 11 && normalized.startsWith('01');
  }

  String _phoneToInternalEmail(String phone) {
    final normalized = _normalizePhone(phone);
    return '$normalized@krishibondhu.app';
  }

  String _legacyWebHashSecret(String input) {
    final clean = input.trim().toLowerCase();
    final bytes = utf8.encode('KB_SALT_2026_$clean');
    int hash = 0x811c9dc5;
    for (final b in bytes) {
      hash ^= b;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return base64Url.encode(
      utf8.encode('${hash.toRadixString(16)}_${clean.length}'),
    );
  }

  String _hashSecret(String input) {
    final clean = input.trim().toLowerCase();
    final bytes = utf8.encode('KB_SALT_2026_$clean');
    int hash = 0x811c9dc5;
    for (final b in bytes) {
      hash ^= b;
      final int low = (hash & 0xFFFF) * 0x0193;
      final int high =
          (((hash >> 16) & 0xFFFF) * 0x0193 +
              (hash & 0xFFFF) * 0x0100 +
              (low >> 16)) &
          0xFFFF;
      hash = ((high << 16) | (low & 0xFFFF)) & 0xFFFFFFFF;
    }
    return base64Url.encode(
      utf8.encode('${hash.toRadixString(16)}_${clean.length}'),
    );
  }

  String _mapAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'ইমেইল/মোবাইল নম্বর অথবা পাসওয়ার্ড ভুল হয়েছে!';
      case 'too-many-requests':
        return 'অনেকবার ভুল চেষ্টার কারণে সাময়িকভাবে লগইন বন্ধ আছে। ১৫–২০ মিনিট পর আবার চেষ্টা করুন।';
      case 'network-request-failed':
        return 'ইন্টারনেট সংযোগ চেক করুন!';
      default:
        return e.message ?? 'লগইন ব্যর্থ হয়েছে';
    }
  }

  void _throwIfBlocked(UserMap data) {
    if (data['isSuperAdmin'] == true) return;
    if (data['isBlocked'] == true) {
      final reason = (data['blockedReason'] ?? '').toString().trim();
      throw Exception(
        reason.isNotEmpty
            ? 'আপনার অ্যাকাউন্টটি ব্লক করা হয়েছে। কারণ: $reason'
            : 'নিরাপত্তা জনিত কারণে আপনার অ্যাকাউন্টটি ব্লক করা হয়েছে।',
      );
    }
  }

  Future<void> _savePhoneLookup(String phone, String email, String uid) async {
    final cleanPhone = _normalizePhone(phone);
    if (cleanPhone.length != 11) return;
    try {
      await _firestore.collection('phone_lookup').doc(cleanPhone).set({
        'email': email.trim().toLowerCase(),
        'uid': uid,
        'updatedAt': DateTime.now().toIso8601String(),
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  UserFuture getCurrentUserData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? savedUid = prefs.getString(_savedUidKey);
      final String? targetUid = (savedUid != null && savedUid.isNotEmpty)
          ? savedUid
          : _auth.currentUser?.uid;

      if (targetUid == null) return null;

      final doc = await _firestore.collection('users').doc(targetUid).get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        if (data['isSuperAdmin'] != true && data['isBlocked'] == true) {
          await _clearSessionUid();
          await _auth.signOut();
          return null;
        }
        // ব্যাকগ্রাউন্ডে পুরনো অ্যাকাউন্টের জন্য phone_lookup তৈরি করে রাখবে
        final p = (data['phone'] ?? '').toString();
        final em = (data['email'] ?? '').toString();
        if (p.isNotEmpty && em.isNotEmpty) {
          _savePhoneLookup(p, em, doc.id);
        }
        return UserModel.fromMap({'uid': doc.id, ...data});
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  UserFuture registerUser({
    required String name,
    required String phone,
    required String email,
    required String password,
    required String zilla,
    required String upazila,
    required String union,
    required String securityQuestion,
    required String securityAnswer,
  }) async {
    try {
      final String cleanPhone = _normalizePhone(phone);
      if (cleanPhone.length != 11 || !cleanPhone.startsWith('01')) {
        throw Exception('সঠিক ১১ সংখ্যার বাংলাদেশি মোবাইল নম্বর দিন!');
      }

      if (password.trim().length < 8) {
        throw Exception('পাসওয়ার্ড কমপক্ষে ৮ অক্ষরের হতে হবে!');
      }

      if (securityAnswer.trim().isEmpty) {
        throw Exception('নিরাপত্তা প্রশ্নের উত্তর দিন!');
      }

      final String cleanEmail = email.trim().toLowerCase();
      final String authEmail = cleanEmail.isNotEmpty
          ? cleanEmail
          : _phoneToInternalEmail(cleanPhone);

      final UserCredential credential = await _auth
          .createUserWithEmailAndPassword(
            email: authEmail,
            password: password.trim(),
          );

      if (credential.user != null) {
        final newUser = UserModel(
          uid: credential.user!.uid,
          name: name.trim(),
          phone: cleanPhone,
          email: cleanEmail.isNotEmpty ? cleanEmail : authEmail,
          zilla: zilla.trim(),
          upazila: upazila.trim(),
          union: union.trim(),
          role: 'Farmer',
          isAdmin: false,
          isSuperAdmin: false,
          securityQuestion: securityQuestion.trim(),
          securityAnswerHash: _hashSecret(securityAnswer),
        );

        await Future.wait([
          _firestore.collection('users').doc(newUser.uid).set(newUser.toMap()),
          _savePhoneLookup(cleanPhone, newUser.email, newUser.uid),
        ]);

        await _saveSessionUid(newUser.uid);
        return newUser;
      }
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        throw Exception(
          'এই ইমেইল বা মোবাইল নম্বর দিয়ে আগেই অ্যাকাউন্ট খোলা আছে!',
        );
      } else if (e.code == 'weak-password') {
        throw Exception('পাসওয়ার্ডটি আরও শক্তিশালী করুন (কমপক্ষে ৮ অক্ষর)।');
      }
      throw Exception(_mapAuthError(e));
    } catch (e) {
      throw Exception(e.toString().replaceAll('Exception: ', ''));
    }
  }

  UserFuture loginUser({
    required String identifier,
    required String password,
  }) async {
    try {
      final String rawInput = identifier.trim();
      final String cleanPass = password.trim();
      String authEmail = rawInput.toLowerCase();
      String? phoneDigits;

      if (_isPhoneInput(rawInput)) {
        phoneDigits = _normalizePhone(rawInput);
        // ১. আগে ফাস্ট phone_lookup ডকুমেন্ট থেকে ইমেইল খুঁজবে
        try {
          final lookupDoc = await _firestore
              .collection('phone_lookup')
              .doc(phoneDigits)
              .get();
          if (lookupDoc.exists && lookupDoc.data() != null) {
            final mappedEmail = (lookupDoc.data()!['email'] ?? '')
                .toString()
                .trim();
            if (mappedEmail.isNotEmpty) {
              authEmail = mappedEmail.toLowerCase();
            } else {
              authEmail = _phoneToInternalEmail(phoneDigits);
            }
          } else {
            authEmail = _phoneToInternalEmail(phoneDigits);
          }
        } catch (_) {
          authEmail = _phoneToInternalEmail(phoneDigits);
        }
      }

      // ২. সরাসরি Firebase Auth-এ ফাস্ট সাইন-ইন
      final UserCredential credential = await _auth.signInWithEmailAndPassword(
        email: authEmail,
        password: cleanPass,
      );

      if (credential.user != null) {
        final doc = await _firestore
            .collection('users')
            .doc(credential.user!.uid)
            .get();
        if (doc.exists && doc.data() != null) {
          final data = doc.data()!;
          _throwIfBlocked(data);
          await _saveSessionUid(credential.user!.uid);

          // লগইনের পর phone_lookup সিঙ্ক নিশ্চিত করা (পুরনো অ্যাকাউন্টের জন্যও কাজ করবে)
          final savedPhone = (data['phone'] ?? phoneDigits ?? '').toString();
          final savedEmail = (data['email'] ?? authEmail).toString();
          if (savedPhone.isNotEmpty && savedEmail.isNotEmpty) {
            _savePhoneLookup(savedPhone, savedEmail, credential.user!.uid);
          }

          return UserModel.fromMap({'uid': doc.id, ...data});
        }
      }

      throw Exception('ইমেইল/মোবাইল নম্বর অথবা পাসওয়ার্ড ভুল হয়েছে!');
    } on FirebaseAuthException catch (e) {
      throw Exception(_mapAuthError(e));
    } catch (e) {
      throw Exception(e.toString().replaceAll('Exception: ', ''));
    }
  }

  MapFuture fetchRecoveryProfile(String identifier) async {
    final String rawInput = identifier.trim();
    if (rawInput.isEmpty) {
      throw Exception('মোবাইল নম্বর অথবা ইমেইল দিন!');
    }

    try {
      if (_isPhoneInput(rawInput)) {
        final phone = _normalizePhone(rawInput);
        final lookup = await _firestore
            .collection('phone_lookup')
            .doc(phone)
            .get();
        if (lookup.exists && lookup.data() != null) {
          final email = (lookup.data()!['email'] ?? '').toString().trim();
          final hasRealEmail =
              email.isNotEmpty && !email.endsWith('@krishibondhu.app');
          return {
            'uid': (lookup.data()!['uid'] ?? '').toString(),
            'email': email,
            'hasRealEmail': hasRealEmail,
            'securityQuestion': '',
            'hasSecurityQuestion': false,
          };
        }
      }

      return {
        'email': rawInput.contains('@') ? rawInput.toLowerCase() : '',
        'hasRealEmail': rawInput.contains('@'),
        'securityQuestion': '',
        'hasSecurityQuestion': false,
      };
    } catch (_) {
      return {
        'email': rawInput.contains('@') ? rawInput.toLowerCase() : '',
        'hasRealEmail': rawInput.contains('@'),
        'securityQuestion': '',
        'hasSecurityQuestion': false,
      };
    }
  }

  VoidFuture sendEmailResetLink(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim().toLowerCase());
    } on FirebaseAuthException catch (e) {
      throw Exception(_mapAuthError(e));
    }
  }

  StringFuture verifySecurityAnswerAndGenerateCode({
    required String uid,
    required String answer,
  }) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    if (!doc.exists || doc.data() == null) {
      throw Exception('ইউজার তথ্য পাওয়া যায়নি!');
    }

    final data = doc.data()!;
    _throwIfBlocked(data);

    final String savedHash = (data['securityAnswerHash'] ?? '').toString();
    final bool isAnswerValid =
        savedHash.isNotEmpty &&
        (savedHash == _hashSecret(answer) ||
            savedHash == _legacyWebHashSecret(answer));

    if (!isAnswerValid) {
      throw Exception('নিরাপত্তা প্রশ্নের উত্তর সঠিক হয়নি!');
    }

    final String code = (100000 + Random.secure().nextInt(900000)).toString();
    final String expiresAt = DateTime.now()
        .add(const Duration(minutes: 5))
        .toIso8601String();

    await _firestore.collection('users').doc(uid).update({
      'tempResetCode': code,
      'tempResetExpiresAt': expiresAt,
    });

    return code;
  }

  VoidFuture completeResetWithCode({
    required String uid,
    required String code,
    required String newPassword,
  }) async {
    if (newPassword.trim().length < 8) {
      throw Exception('নতুন পাসওয়ার্ড কমপক্ষে ৮ অক্ষরের হতে হবে!');
    }

    final doc = await _firestore.collection('users').doc(uid).get();
    if (!doc.exists || doc.data() == null) {
      throw Exception('ইউজার তথ্য পাওয়া যায়নি!');
    }

    final data = doc.data()!;
    _throwIfBlocked(data);

    final String savedCode = (data['tempResetCode'] ?? '').toString();
    final String expiryStr = (data['tempResetExpiresAt'] ?? '').toString();

    if (savedCode.isEmpty || savedCode != code.trim()) {
      throw Exception('ভুল রিসেট কোড দিয়েছেন!');
    }

    final DateTime? expiry = DateTime.tryParse(expiryStr);
    if (expiry == null || DateTime.now().isAfter(expiry)) {
      throw Exception('রিসেট কোডের মেয়াদ শেষ হয়ে গেছে! আবার চেষ্টা করুন।');
    }

    await _firestore.collection('users').doc(uid).update({
      'overridePasswordHash': _hashSecret(newPassword),
      'tempResetCode': FieldValue.delete(),
      'tempResetExpiresAt': FieldValue.delete(),
    });
  }

  VoidFuture updateUserProfile({
    required String uid,
    required String name,
    required String zilla,
    required String upazila,
    required String union,
    required double totalLandDecimal,
    String? photoBase64,
  }) async {
    try {
      final UserMap updateData = {
        'name': name.trim(),
        'zilla': zilla.trim(),
        'upazila': upazila.trim(),
        'union': union.trim(),
        'totalLandDecimal': totalLandDecimal,
      };
      if (photoBase64 != null) {
        updateData['photoBase64'] = photoBase64;
      }
      await _firestore.collection('users').doc(uid).update(updateData);
      await logUserActivity(
        userId: uid,
        userName: name.trim(),
        actionType: 'USER_UPDATED',
        details:
            'প্রোফাইল তথ্য আপডেট করেছেন (${union.trim()}, ${upazila.trim()}, ${zilla.trim()}, জমি: $totalLandDecimal শতাংশ)',
      );
    } catch (e) {
      throw Exception('প্রোফাইল আপডেট করতে সমস্যা হয়েছে: $e');
    }
  }

  VoidFuture changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (newPassword.trim().length < 8) {
      throw Exception('নতুন পাসওয়ার্ড কমপক্ষে ৮ অক্ষরের হতে হবে!');
    }
    try {
      final User? user = _auth.currentUser;
      if (user == null || user.email == null) {
        throw Exception('ইউজার লগইন অবস্থায় নেই!');
      }

      final AuthCredential credential = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword.trim(),
      );

      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(newPassword.trim());

      await _firestore.collection('users').doc(user.uid).update({
        'overridePasswordHash': FieldValue.delete(),
      });
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        throw Exception('বর্তমান পাসওয়ার্ড সঠিক হয়নি!');
      }
      throw Exception(_mapAuthError(e));
    } catch (e) {
      throw Exception(e.toString().replaceAll('Exception: ', ''));
    }
  }

  VoidFuture switchAdminViewMode(UserModel user, String targetView) async {
    if (!user.isAdmin && !user.isSuperAdmin) {
      throw Exception(
        'অননুমোদিত অ্যাক্সেস! শুধুমাত্র অ্যাডমিন মোড পরিবর্তন করতে পারবেন।',
      );
    }
    if (targetView != 'Admin' && targetView != 'Farmer') return;

    await _firestore.collection('users').doc(user.uid).update({
      'role': targetView,
    });
  }

  VoidFuture setUserAdminPrivilege({
    required UserModel currentAdmin,
    required String targetUserUid,
    required bool grantAdmin,
  }) async {
    if (!currentAdmin.isSuperAdmin) {
      throw Exception(
        'কেবল সুপার অ্যাডমিন নতুন সাব-অ্যাডমিন অনুমোদন বা বাতিল করতে পারবেন!',
      );
    }
    try {
      await _firestore.collection('users').doc(targetUserUid).update({
        'isAdmin': grantAdmin,
        'role': grantAdmin ? 'Admin' : 'Farmer',
      });

      await _firestore.collection('admin_audit_logs').add({
        'actorUid': currentAdmin.uid,
        'actorName': currentAdmin.name,
        'actorRole': 'SuperAdmin',
        'action': grantAdmin ? 'GRANT_SUB_ADMIN' : 'REVOKE_SUB_ADMIN',
        'targetUid': targetUserUid,
        'details': grantAdmin
            ? 'Granted Sub-Admin access'
            : 'Revoked Sub-Admin access',
        'timestamp': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      throw Exception('পারমিশন আপডেট করা যায়নি: $e');
    }
  }

  VoidFuture deleteUserAccount(String uid) async {
    try {
      final User? user = _auth.currentUser;
      if (user == null) {
        throw Exception('ইউজার লগইন অবস্থায় নেই! পুনরায় লগইন করুন।');
      }

      await logUserActivity(
        userId: uid,
        userName: user.email ?? uid,
        actionType: 'USER_REMOVED',
        details: 'নিজের অ্যাকাউন্ট ও ডেটা রিমুভ করেছেন',
      );
      await _firestore.collection('users').doc(uid).delete();
      await user.delete();
      await _clearSessionUid();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        throw Exception(
          'নিরাপত্তার জন্য একবার লগআউট করে পুনরায় লগইন করুন, তারপর অ্যাকাউন্ট ডিলিট করুন।',
        );
      }
      throw Exception(_mapAuthError(e));
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        throw Exception(
          'Firestore Permission Denied! Firebase Console-এর Firestore Rules Publish করুন।',
        );
      }
      throw Exception(e.message ?? 'ডাটাবেস এরর হয়েছে');
    } catch (e) {
      throw Exception(e.toString().replaceAll('Exception: ', ''));
    }
  }

  VoidFuture logoutUser() async {
    await _clearSessionUid();
    await _auth.signOut();
  }
}
