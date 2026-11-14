import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../core/constants/game_constants.dart';
import '../models/auth_user.dart';
import '../services/email_service.dart';
import 'app_providers.dart';

class AuthState {
  final AuthUser? user;
  final bool isLoading;
  final String? errorMessage;

  const AuthState({this.user, this.isLoading = false, this.errorMessage});

  bool get isAuthenticated => user != null;
  bool get isGuest => user?.isGuest ?? true;

  AuthState copyWith({
    AuthUser? user,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    bool clearUser = false,
  }) {
    return AuthState(
      user: clearUser ? null : (user ?? this.user),
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  static const Set<String> _disposableDomains = {
    'mailinator.com',
    'tempmail.com',
    '10minutemail.com',
    'guerrillamail.com',
    'yopmail.com',
    'trashmail.com',
    'sharklasers.com',
    'dispostable.com',
    'getairmail.com',
    'mytempmail.com',
    'throwawaymail.com',
    'crazymailing.com',
    'temp-mail.org',
    'fakeinbox.com',
    'burnermail.io',
    'nada.ltd',
    'getnada.com',
    'tempinbox.com',
  };

  static bool isDisposableEmail(String email) {
    final parts = email.toLowerCase().trim().split('@');
    if (parts.length != 2) return false;
    final domain = parts[1];
    return _disposableDomains.contains(domain);
  }

  @override
  AuthState build() {
    final storage = ref.watch(storageServiceProvider);
    final activeEmail = storage.loadActiveSessionUserEmail();

    if (activeEmail != null && activeEmail.isNotEmpty) {
      // Check session inactivity timeout (e.g. 30 days)
      final lastActive = storage.loadSessionLastActive();
      if (lastActive != null) {
        final daysInactive = DateTime.now().difference(lastActive).inDays;
        if (daysInactive >= GameConstants.sessionInactivityDaysLimit) {
          // Session timed out: automatically log out and require re-login
          storage.saveActiveSessionUserEmail(null);
          storage.saveSessionLastActive(null);
          final defaultGuest = AuthUser(
            id: 'guest_default',
            email: '',
            displayName: 'Pawkets user',
            isGuest: true,
            createdAt: DateTime.now(),
          );
          return AuthState(
            user: defaultGuest,
            isLoading: false,
            errorMessage: 'Session expired due to 30 days of inactivity. Please log in again.',
          );
        }
      }

      // Session still valid: update last active timestamp
      storage.saveSessionLastActive(DateTime.now());

      final db = storage.loadUsersDatabase();
      final record = db[activeEmail.toLowerCase()];
      if (record != null) {
        try {
          final user = AuthUser.fromJson(record);
          return AuthState(user: user, isLoading: false);
        } catch (_) {}
      }
    }

    // Default guest mode when no active account is signed in
    final defaultGuest = AuthUser(
      id: 'guest_default',
      email: '',
      displayName: 'Pawkets user',
      isGuest: true,
      createdAt: DateTime.now(),
    );
    return AuthState(user: defaultGuest, isLoading: false);
  }

  static String? validatePasswordComplexity(String password) {
    if (password.length < 8) {
      return 'Password must be at least 8 characters long';
    }
    if (!RegExp(r'[A-Z]').hasMatch(password)) {
      return 'Password must contain at least one uppercase letter (A-Z)';
    }
    if (!RegExp(r'[a-z]').hasMatch(password)) {
      return 'Password must contain at least one lowercase letter (a-z)';
    }
    if (!RegExp(r'[!@#$%^&*(),.?":{}|<>_~+=\-\[\]\\;/]').hasMatch(password)) {
      return 'Password must contain at least one symbol or special character';
    }
    return null;
  }

  static String _hashPassword(String password, String salt) {
    final bytes = utf8.encode('$salt:$password:habitpet_salt_v1');
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  static String _generateSalt() {
    return const Uuid().v4().replaceAll('-', '');
  }

  Future<bool> signInWithEmail(String email, String password) async {
    final trimmedEmail = email.trim().toLowerCase();
    if (trimmedEmail.isEmpty || !trimmedEmail.contains('@')) {
      state = state.copyWith(
        errorMessage: 'Please enter a valid email address',
      );
      return false;
    }
    if (isDisposableEmail(trimmedEmail)) {
      state = state.copyWith(
        errorMessage:
            'Temporary or disposable email addresses are not permitted',
      );
      return false;
    }
    if (password.isEmpty) {
      state = state.copyWith(errorMessage: 'Please enter your password');
      return false;
    }

    state = state.copyWith(isLoading: true, clearError: true);
    await Future.delayed(const Duration(milliseconds: 400));

    final storage = ref.read(storageServiceProvider);
    final db = storage.loadUsersDatabase();

    if (!db.containsKey(trimmedEmail)) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Account not found. Please sign up or continue as Guest.',
      );
      return false;
    }

    final userRecord = db[trimmedEmail]!;
    final targetUser = AuthUser.fromJson(userRecord);

    if (targetUser.authProvider == 'google') {
      state = state.copyWith(
        isLoading: false,
        errorMessage:
            'This account was created with Google. Please use Google Sign In.',
      );
      return false;
    }

    final computedHash = _hashPassword(password, targetUser.salt);
    if (computedHash != targetUser.passwordHash) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Password does not match our records',
      );
      return false;
    }

    final updatedUser = targetUser.copyWith(lastLoginAt: DateTime.now());
    db[trimmedEmail] = updatedUser.toJson();
    await storage.saveUsersDatabase(db);
    await storage.saveActiveSessionUserEmail(trimmedEmail);
    await storage.saveSessionLastActive(DateTime.now());
    await storage.saveHasCompletedAuthGate(true);

    ref.read(habitsProvider.notifier).reload(storage.loadHabits());
    ref.read(petProvider.notifier).reload(storage.loadPet());
    ref.read(profileProvider.notifier).reload(storage.loadProfile());

    state = AuthState(user: updatedUser, isLoading: false);
    return true;
  }

  /// Request 6-digit OTP code to create a brand new account
  Future<String?> generateRegistrationOtp({
    required String email,
    required String password,
    required String name,
    required bool acceptedPrivacyPolicy,
  }) async {
    final trimmedEmail = email.trim().toLowerCase();
    final trimmedName = name.trim().isNotEmpty ? name.trim() : 'Pawkets user';

    if (trimmedEmail.isEmpty || !trimmedEmail.contains('@')) {
      state = state.copyWith(
        errorMessage: 'Please provide a valid email address',
      );
      return null;
    }
    if (isDisposableEmail(trimmedEmail)) {
      state = state.copyWith(
        errorMessage:
            'Temporary or disposable email addresses are not permitted',
      );
      return null;
    }
    final complexityError = validatePasswordComplexity(password);
    if (complexityError != null) {
      state = state.copyWith(errorMessage: complexityError);
      return null;
    }
    if (!acceptedPrivacyPolicy) {
      state = state.copyWith(
        errorMessage: 'Please accept the Terms of Service & Privacy Policy',
      );
      return null;
    }

    final storage = ref.read(storageServiceProvider);
    final db = storage.loadUsersDatabase();

    if (db.containsKey(trimmedEmail)) {
      state = state.copyWith(
        errorMessage:
            'An account with this email already exists. Please sign in.',
      );
      return null;
    }

    // Generate deterministic 6-digit OTP based on email and time slot
    final code = (100000 + (DateTime.now().millisecondsSinceEpoch % 900000))
        .toString();
    final expiresAt = DateTime.now().add(const Duration(minutes: 10));

    await storage.savePendingOtp({
      'email': trimmedEmail,
      'name': trimmedName,
      'password': password,
      'code': code,
      'expiresAt': expiresAt.toIso8601String(),
    });

    // Dispatch real email via Brevo v3 transactional service asynchronously
    EmailService.sendOtpEmail(
      toEmail: trimmedEmail,
      recipientName: trimmedName,
      otpCode: code,
    ).ignore();

    state = state.copyWith(clearError: true);
    return code;
  }

  /// Verifies OTP code and finalizes new user account creation
  Future<bool> verifyOtpAndCompleteSignUp(String inputCode) async {
    state = state.copyWith(isLoading: true, clearError: true);
    await Future.delayed(const Duration(milliseconds: 300));

    final storage = ref.read(storageServiceProvider);
    final pending = storage.loadPendingOtp();

    if (pending == null) {
      state = state.copyWith(
        isLoading: false,
        errorMessage:
            'No pending registration found. Please submit registration again.',
      );
      return false;
    }

    final correctCode = pending['code'] as String?;
    final expiresAtStr = pending['expiresAt'] as String?;
    final expiresAt = expiresAtStr != null
        ? DateTime.parse(expiresAtStr)
        : DateTime.now();

    if (DateTime.now().isAfter(expiresAt)) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Verification code expired. Please request a new code.',
      );
      return false;
    }

    if (inputCode.trim() != correctCode) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Invalid 6-digit code. Please enter the correct code.',
      );
      return false;
    }

    // Code matches: complete signup
    final trimmedEmail = pending['email'] as String;
    final trimmedName = pending['name'] as String;
    final password = pending['password'] as String;

    final db = storage.loadUsersDatabase();
    final salt = _generateSalt();
    final hash = _hashPassword(password, salt);

    final newUser = AuthUser(
      id: const Uuid().v4(),
      email: trimmedEmail,
      displayName: trimmedName,
      isGuest: false,
      passwordHash: hash,
      salt: salt,
      createdAt: DateTime.now(),
      isOtpVerified: true,
      lastLoginAt: DateTime.now(),
      authProvider: 'email',
    );

    db[trimmedEmail] = newUser.toJson();
    await storage.saveUsersDatabase(db);
    await storage.saveActiveSessionUserEmail(trimmedEmail);
    await storage.saveSessionLastActive(DateTime.now());
    await storage.saveHasCompletedAuthGate(true);
    await storage.savePendingOtp(null);

    // Initialize fresh new-user progress (0 habits, Level 1 egg with 0 XP, 0 lifetime XP)
    await storage.initCleanUserData(trimmedEmail, trimmedName);

    ref.read(habitsProvider.notifier).reload([]);
    ref.read(petProvider.notifier).reload(storage.loadPet());
    ref.read(profileProvider.notifier).reload(storage.loadProfile());

    state = AuthState(user: newUser, isLoading: false);
    return true;
  }

  /// Sign in or register using Google account identity
  Future<bool> signInWithGoogle({
    required String googleEmail,
    required String googleDisplayName,
  }) async {
    final cleanEmail = googleEmail.trim().toLowerCase();
    final cleanName = googleDisplayName.trim().isNotEmpty
        ? googleDisplayName.trim()
        : 'Pawkets user';

    if (isDisposableEmail(cleanEmail)) {
      state = state.copyWith(
        errorMessage: 'Temporary or disposable emails are not permitted',
      );
      return false;
    }

    state = state.copyWith(isLoading: true, clearError: true);
    await Future.delayed(const Duration(milliseconds: 350));

    final storage = ref.read(storageServiceProvider);
    final db = storage.loadUsersDatabase();

    AuthUser targetUser;
    final isExisting = db.containsKey(cleanEmail);

    if (isExisting) {
      targetUser = AuthUser.fromJson(db[cleanEmail]!)
          .copyWith(lastLoginAt: DateTime.now(), displayName: cleanName);
    } else {
      targetUser = AuthUser(
        id: const Uuid().v4(),
        email: cleanEmail,
        displayName: cleanName,
        isGuest: false,
        passwordHash: '',
        salt: '',
        createdAt: DateTime.now(),
        isOtpVerified: true,
        lastLoginAt: DateTime.now(),
        authProvider: 'google',
      );
      await storage.initCleanUserData(cleanEmail, cleanName);
    }

    db[cleanEmail] = targetUser.toJson();
    await storage.saveUsersDatabase(db);
    await storage.saveActiveSessionUserEmail(cleanEmail);
    await storage.saveSessionLastActive(DateTime.now());
    await storage.saveHasCompletedAuthGate(true);

    // Reload active Riverpod state with user's data
    ref.read(habitsProvider.notifier).reload(storage.loadHabits());
    ref.read(petProvider.notifier).reload(storage.loadPet());
    ref.read(profileProvider.notifier).reload(storage.loadProfile());

    state = AuthState(user: targetUser, isLoading: false);
    return true;
  }

  Future<bool> signUpWithEmail(
    String email,
    String password,
    String name, {
    required bool acceptedPrivacyPolicy,
  }) async {
    final code = await generateRegistrationOtp(
      email: email,
      password: password,
      name: name,
      acceptedPrivacyPolicy: acceptedPrivacyPolicy,
    );
    if (code == null) return false;
    return verifyOtpAndCompleteSignUp(code);
  }

  /// Request 6-digit OTP to change password
  Future<String?> generatePasswordChangeOtp({
    required String currentPassword,
    required String newPassword,
  }) async {
    final currentUser = state.user;
    if (currentUser == null || currentUser.isGuest) {
      state = state.copyWith(
        errorMessage: 'Sign in to an account to change password',
      );
      return null;
    }
    if (currentUser.authProvider == 'google') {
      state = state.copyWith(
        errorMessage: 'Google accounts cannot change password directly',
      );
      return null;
    }
    final complexityError = validatePasswordComplexity(newPassword);
    if (complexityError != null) {
      state = state.copyWith(errorMessage: complexityError);
      return null;
    }

    final storage = ref.read(storageServiceProvider);
    final db = storage.loadUsersDatabase();
    final userRecord = db[currentUser.email.toLowerCase()];

    if (userRecord == null) {
      state = state.copyWith(
        errorMessage: 'Account record not found in database',
      );
      return null;
    }

    final currentRecordUser = AuthUser.fromJson(userRecord);
    final currentHash = _hashPassword(currentPassword, currentRecordUser.salt);

    if (currentHash != currentRecordUser.passwordHash) {
      state = state.copyWith(errorMessage: 'Current password is incorrect');
      return null;
    }

    // Generate deterministic 6-digit OTP code for password change
    final code = (100000 + (DateTime.now().millisecondsSinceEpoch % 900000))
        .toString();
    final expiresAt = DateTime.now().add(const Duration(minutes: 10));

    await storage.savePendingOtp({
      'type': 'change_password',
      'email': currentUser.email,
      'newPassword': newPassword,
      'code': code,
      'expiresAt': expiresAt.toIso8601String(),
    });

    EmailService.sendOtpEmail(
      toEmail: currentUser.email,
      recipientName: currentUser.displayName,
      otpCode: code,
      reason: OtpReason.changePassword,
    ).ignore();

    state = state.copyWith(clearError: true);
    return code;
  }

  /// Verify OTP and update password
  Future<bool> verifyOtpAndChangePassword(String inputCode) async {
    state = state.copyWith(isLoading: true, clearError: true);
    await Future.delayed(const Duration(milliseconds: 300));

    final storage = ref.read(storageServiceProvider);
    final pending = storage.loadPendingOtp();

    if (pending == null || pending['type'] != 'change_password') {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'No pending password change request found.',
      );
      return false;
    }

    final correctCode = pending['code'] as String?;
    final expiresAtStr = pending['expiresAt'] as String?;
    final expiresAt = expiresAtStr != null
        ? DateTime.parse(expiresAtStr)
        : DateTime.now();

    if (DateTime.now().isAfter(expiresAt)) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Verification code expired. Please request a new code.',
      );
      return false;
    }

    if (inputCode.trim() != correctCode) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Invalid 6-digit code. Please enter the correct code.',
      );
      return false;
    }

    final email = pending['email'] as String;
    final newPassword = pending['newPassword'] as String;

    final db = storage.loadUsersDatabase();
    final userRecord = db[email.toLowerCase()];
    if (userRecord == null) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Account not found',
      );
      return false;
    }

    final currentRecordUser = AuthUser.fromJson(userRecord);
    final newSalt = _generateSalt();
    final newHash = _hashPassword(newPassword, newSalt);

    final updatedUser = currentRecordUser.copyWith(
      passwordHash: newHash,
      salt: newSalt,
      lastLoginAt: DateTime.now(),
    );

    db[email.toLowerCase()] = updatedUser.toJson();
    await storage.saveUsersDatabase(db);
    await storage.savePendingOtp(null);

    state = state.copyWith(
      user: updatedUser,
      isLoading: false,
      clearError: true,
    );
    return true;
  }

  /// Request 6-digit OTP for permanent account deletion
  Future<String?> generateDeleteAccountOtp() async {
    final currentUser = state.user;
    if (currentUser == null || currentUser.isGuest) {
      state = state.copyWith(
        errorMessage: 'Sign in to an account to delete it',
      );
      return null;
    }

    final storage = ref.read(storageServiceProvider);

    final code = (100000 + (DateTime.now().millisecondsSinceEpoch % 900000))
        .toString();
    final expiresAt = DateTime.now().add(const Duration(minutes: 10));

    await storage.savePendingOtp({
      'type': 'delete_account',
      'email': currentUser.email,
      'code': code,
      'expiresAt': expiresAt.toIso8601String(),
    });

    EmailService.sendOtpEmail(
      toEmail: currentUser.email,
      recipientName: currentUser.displayName,
      otpCode: code,
      reason: OtpReason.deleteAccount,
    ).ignore();

    state = state.copyWith(clearError: true);
    return code;
  }

  /// Verify OTP and permanently delete account and user data
  Future<bool> verifyOtpAndDeleteAccount(String inputCode) async {
    state = state.copyWith(isLoading: true, clearError: true);
    await Future.delayed(const Duration(milliseconds: 300));

    final storage = ref.read(storageServiceProvider);
    final pending = storage.loadPendingOtp();

    if (pending == null || pending['type'] != 'delete_account') {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'No pending account deletion request found.',
      );
      return false;
    }

    final correctCode = pending['code'] as String?;
    final expiresAtStr = pending['expiresAt'] as String?;
    final expiresAt = expiresAtStr != null
        ? DateTime.parse(expiresAtStr)
        : DateTime.now();

    if (DateTime.now().isAfter(expiresAt)) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Verification code expired. Please request a new code.',
      );
      return false;
    }

    if (inputCode.trim() != correctCode) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Invalid 6-digit code. Please enter the correct code.',
      );
      return false;
    }

    final email = pending['email'] as String;
    final db = storage.loadUsersDatabase();
    db.remove(email.toLowerCase());
    await storage.saveUsersDatabase(db);
    await storage.saveActiveSessionUserEmail(null);
    await storage.saveSessionLastActive(null);
    await storage.savePendingOtp(null);
    await storage.resetAllData();

    ref.read(habitsProvider.notifier).reload([]);
    ref.read(petProvider.notifier).reload(storage.loadPet());
    ref.read(profileProvider.notifier).reload(storage.loadProfile());

    final guestUser = AuthUser(
      id: 'guest_default',
      email: '',
      displayName: 'Pawkets user',
      isGuest: true,
      createdAt: DateTime.now(),
    );

    state = AuthState(user: guestUser, isLoading: false);
    return true;
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final code = await generatePasswordChangeOtp(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
    if (code == null) return false;
    return verifyOtpAndChangePassword(code);
  }

  Future<void> continueAsGuest() async {
    state = state.copyWith(isLoading: true, clearError: true);
    await Future.delayed(const Duration(milliseconds: 150));

    final storage = ref.read(storageServiceProvider);
    await storage.saveActiveSessionUserEmail(null);
    await storage.saveSessionLastActive(null);
    await storage.saveHasCompletedAuthGate(true);

    ref.read(habitsProvider.notifier).reload(storage.loadHabits());
    ref.read(petProvider.notifier).reload(storage.loadPet());
    ref.read(profileProvider.notifier).reload(storage.loadProfile());

    final guestUser = AuthUser(
      id: 'guest_default',
      email: '',
      displayName: 'Pawkets user',
      isGuest: true,
      createdAt: DateTime.now(),
    );

    state = AuthState(user: guestUser, isLoading: false);
  }

  Future<void> signOut() async {
    final storage = ref.read(storageServiceProvider);
    await storage.saveActiveSessionUserEmail(null);
    await storage.saveSessionLastActive(null);

    ref.read(habitsProvider.notifier).reload(storage.loadHabits());
    ref.read(petProvider.notifier).reload(storage.loadPet());
    ref.read(profileProvider.notifier).reload(storage.loadProfile());

    final guestUser = AuthUser(
      id: 'guest_default',
      email: '',
      displayName: 'Pawkets user',
      isGuest: true,
      createdAt: DateTime.now(),
    );
    state = AuthState(user: guestUser, isLoading: false);
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
