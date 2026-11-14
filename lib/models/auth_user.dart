class AuthUser {
  final String id;
  final String email;
  final String displayName;
  final bool isGuest;
  final String passwordHash;
  final String salt;
  final DateTime createdAt;
  final bool isOtpVerified;
  final DateTime lastLoginAt;
  final String authProvider; // 'email' or 'google'

  const AuthUser({
    required this.id,
    required this.email,
    required this.displayName,
    this.isGuest = false,
    this.passwordHash = '',
    this.salt = '',
    required this.createdAt,
    this.isOtpVerified = false,
    DateTime? lastLoginAt,
    this.authProvider = 'email',
  }) : lastLoginAt = lastLoginAt ?? createdAt;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'displayName': displayName,
      'isGuest': isGuest,
      'passwordHash': passwordHash,
      'salt': salt,
      'createdAt': createdAt.toIso8601String(),
      'isOtpVerified': isOtpVerified,
      'lastLoginAt': lastLoginAt.toIso8601String(),
      'authProvider': authProvider,
    };
  }

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    final parsedCreatedAt = json['createdAt'] != null
        ? DateTime.parse(json['createdAt'] as String)
        : DateTime.now();
    return AuthUser(
      id: json['id'] as String,
      email: json['email'] as String? ?? '',
      displayName: json['displayName'] as String? ?? 'Pawkets user',
      isGuest: json['isGuest'] as bool? ?? false,
      passwordHash: json['passwordHash'] as String? ?? '',
      salt: json['salt'] as String? ?? '',
      createdAt: parsedCreatedAt,
      isOtpVerified: json['isOtpVerified'] as bool? ?? true,
      lastLoginAt: json['lastLoginAt'] != null
          ? DateTime.parse(json['lastLoginAt'] as String)
          : parsedCreatedAt,
      authProvider: json['authProvider'] as String? ?? 'email',
    );
  }

  AuthUser copyWith({
    String? id,
    String? email,
    String? displayName,
    bool? isGuest,
    String? passwordHash,
    String? salt,
    DateTime? createdAt,
    bool? isOtpVerified,
    DateTime? lastLoginAt,
    String? authProvider,
  }) {
    return AuthUser(
      id: id ?? this.id,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      isGuest: isGuest ?? this.isGuest,
      passwordHash: passwordHash ?? this.passwordHash,
      salt: salt ?? this.salt,
      createdAt: createdAt ?? this.createdAt,
      isOtpVerified: isOtpVerified ?? this.isOtpVerified,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
      authProvider: authProvider ?? this.authProvider,
    );
  }
}

