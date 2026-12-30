typedef UserModelMap = Map<String, dynamic>;

class UserModel {
  final String uid;
  final String name;
  final String phone;
  final String email;
  final String zilla;
  final String upazila;
  final String union;
  final String role;
  final bool isAdmin;
  final bool isSuperAdmin;
  final double totalLandDecimal;
  final String securityQuestion;
  final String securityAnswerHash;
  final String photoBase64;
  final bool isBlocked;
  final String blockedReason;
  final String blockedAt;

  UserModel({
    required this.uid,
    required this.name,
    required this.phone,
    required this.email,
    required this.zilla,
    required this.upazila,
    required this.union,
    required this.role,
    this.isAdmin = false,
    this.isSuperAdmin = false,
    this.totalLandDecimal = 0.0,
    this.securityQuestion = '',
    this.securityAnswerHash = '',
    this.photoBase64 = '',
    this.isBlocked = false,
    this.blockedReason = '',
    this.blockedAt = '',
  });

  String get fullAddress => '$union, $upazila, $zilla';

  UserModelMap toMap() {
    return {
      'uid': uid,
      'name': name,
      'phone': phone,
      'email': email,
      'zilla': zilla,
      'upazila': upazila,
      'union': union,
      'role': role,
      'isAdmin': isAdmin,
      'isSuperAdmin': isSuperAdmin,
      'totalLandDecimal': totalLandDecimal,
      'securityQuestion': securityQuestion,
      'securityAnswerHash': securityAnswerHash,
      'photoBase64': photoBase64,
      'isBlocked': isBlocked,
      'blockedReason': blockedReason,
      'blockedAt': blockedAt,
      'createdAt': DateTime.now().toIso8601String(),
    };
  }

  factory UserModel.fromMap(UserModelMap map) {
    final String parsedRole = map['role'] ?? 'Farmer';
    final bool parsedIsSuperAdmin = map['isSuperAdmin'] ?? false;
    final bool parsedIsAdmin =
        parsedIsSuperAdmin || (map['isAdmin'] ?? (parsedRole == 'Admin'));

    return UserModel(
      uid: map['uid'] ?? '',
      name: map['name'] ?? '',
      phone: map['phone'] ?? '',
      email: map['email'] ?? '',
      zilla: map['zilla'] ?? map['location'] ?? 'Mymensingh',
      upazila: map['upazila'] ?? 'Mymensingh Sadar',
      union: map['union'] ?? '',
      role: parsedIsAdmin ? parsedRole : 'Farmer',
      isAdmin: parsedIsAdmin,
      isSuperAdmin: parsedIsSuperAdmin,
      totalLandDecimal: (map['totalLandDecimal'] ?? 0).toDouble(),
      securityQuestion: map['securityQuestion'] ?? '',
      securityAnswerHash: map['securityAnswerHash'] ?? '',
      photoBase64: map['photoBase64'] ?? '',
      isBlocked: map['isBlocked'] == true,
      blockedReason: (map['blockedReason'] ?? '').toString(),
      blockedAt: (map['blockedAt'] ?? '').toString(),
    );
  }

  UserModel copyWith({
    String? name,
    String? phone,
    String? zilla,
    String? upazila,
    String? union,
    String? role,
    bool? isAdmin,
    bool? isSuperAdmin,
    double? totalLandDecimal,
    String? securityQuestion,
    String? securityAnswerHash,
    String? photoBase64,
    bool? isBlocked,
    String? blockedReason,
    String? blockedAt,
  }) {
    return UserModel(
      uid: uid,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email,
      zilla: zilla ?? this.zilla,
      upazila: upazila ?? this.upazila,
      union: union ?? this.union,
      role: role ?? this.role,
      isAdmin: isAdmin ?? this.isAdmin,
      isSuperAdmin: isSuperAdmin ?? this.isSuperAdmin,
      totalLandDecimal: totalLandDecimal ?? this.totalLandDecimal,
      securityQuestion: securityQuestion ?? this.securityQuestion,
      securityAnswerHash: securityAnswerHash ?? this.securityAnswerHash,
      photoBase64: photoBase64 ?? this.photoBase64,
      isBlocked: isBlocked ?? this.isBlocked,
      blockedReason: blockedReason ?? this.blockedReason,
      blockedAt: blockedAt ?? this.blockedAt,
    );
  }
}
