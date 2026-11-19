import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../core/constants/game_constants.dart';
import '../core/security/security_utils.dart';
import '../models/auth_user.dart';
import '../models/habit.dart';
import '../models/pet.dart';
import '../models/user_profile.dart';
import '../services/email_service.dart';
import 'app_providers.dart';

/// Simple data class for passing hash inputs to a background isolate.
class _HashInput {
  final String password;
  final String salt;
  const _HashInput(this.password, this.salt);
}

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
  AuthNotifier();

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
            displayName: 'Adventurer',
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
      } else {
        // Fallback: active session email is present, but credentials map had not hydrated yet
        // Reconstruct user from local profile so session is never lost across app restarts
        final profile = storage.loadProfile();
        final fallbackUser = AuthUser(
          id: profile.id.isNotEmpty
              ? profile.id
              : 'usr_${activeEmail.replaceAll('@', '_')}',
          email: activeEmail,
          displayName: profile.username.isNotEmpty
              ? profile.username
              : 'Adventurer',
          isGuest: false,
          createdAt: DateTime.now(),
          isOtpVerified: true,
          lastLoginAt: DateTime.now(),
          authProvider: 'email',
        );
        db[activeEmail.toLowerCase()] = fallbackUser.toJson();
        storage.saveUsersDatabase(db);
        return AuthState(user: fallbackUser, isLoading: false);
      }
    }

    // Default guest mode when no active account is signed in
    final defaultGuest = AuthUser(
      id: 'guest_default',
      email: '',
      displayName: 'Adventurer',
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

  static Future<String> _hashPassword(String password, String salt) async {
    // Run PBKDF2 on a background isolate to avoid blocking the UI
    return compute(_hashPasswordIsolate, _HashInput(password, salt));
  }

  static String _hashPasswordIsolate(_HashInput input) {
    final passwordBytes = utf8.encode(input.password);
    final saltBytes = utf8.encode(input.salt);
    final mac = Hmac(sha256, passwordBytes);
    const iterations = 100000;
    const keyLength = 32;

    // PBKDF2 key derivation
    final blockCount = (keyLength / 32).ceil();
    final derivedKey = <int>[];

    for (int i = 1; i <= blockCount; i++) {
      var u = mac.convert(saltBytes + _intToBytes(i)).bytes;
      var t = List<int>.from(u);

      for (int j = 1; j < iterations; j++) {
        u = mac.convert(u).bytes;
        for (int k = 0; k < 32; k++) {
          t[k] ^= u[k];
        }
      }
      derivedKey.addAll(t);
    }

    return derivedKey
        .take(keyLength)
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
  }

  static List<int> _intToBytes(int value) {
    return [
      (value >> 24) & 0xff,
      (value >> 16) & 0xff,
      (value >> 8) & 0xff,
      value & 0xff,
    ];
  }

  static String _legacyHashPassword(String password, String salt) {
    final bytes = utf8.encode('$salt:$password:habitpet_salt_v1');
    return sha256.convert(bytes).toString();
  }

  static String _generateSalt() {
    return const Uuid().v4().replaceAll('-', '');
  }

  static String _generateSecureOtp() {
    final rand = Random.secure();
    return (100000 + rand.nextInt(900000)).toString();
  }

  void clearError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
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

    final storage = ref.read(storageServiceProvider);

    // Check rate limiting / lockout
    final remaining = await storage.remainingLockout();
    if (remaining != null) {
      final minutes = (remaining.inSeconds / 60).ceil();
      state = state.copyWith(
        isLoading: false,
        errorMessage:
            'Too many failed attempts. Please try again in $minutes minute${minutes == 1 ? '' : 's'}.',
      );
      return false;
    }

    await Future.delayed(const Duration(milliseconds: 400));

    final db = storage.loadUsersDatabase();

    // Cloud recovery for a reinstalled app: the credentials row may live
    // only in the cloud. Reading it requires proving the password (the RPC
    // verifies a bcrypt of the derived owner secret), so nothing local
    // changes for a wrong password - progress is applied only after the
    // password is verified again below.
    Map<String, dynamic>? recoveredCloud;
    if (!db.containsKey(trimmedEmail)) {
      try {
        recoveredCloud = await ref
            .read(syncServiceProvider)
            .restoreUserData(
              'profile_$trimmedEmail',
              SecurityUtils.deriveOwnerSecret(trimmedEmail, password),
            );
        if (recoveredCloud != null &&
            recoveredCloud['profile_data'] is Map<String, dynamic>) {
          final profileMap =
              recoveredCloud['profile_data'] as Map<String, dynamic>;
          final authRecord = profileMap['auth_record'] as Map<String, dynamic>?;

          // Rebuild the local verifier from the entered password; the
          // cloud copy never stores passwordHash or salt.
          final freshSalt = _generateSalt();
          final freshHash = await _hashPassword(password, freshSalt);
          final recoveredUser = authRecord != null
              ? AuthUser.fromJson(authRecord)
                  .copyWith(passwordHash: freshHash, salt: freshSalt)
              : AuthUser(
                  id: const Uuid().v4(),
                  email: trimmedEmail,
                  displayName: (profileMap['username'] as String?)?.isNotEmpty == true
                      ? profileMap['username'] as String
                      : 'Adventurer',
                  isGuest: false,
                  passwordHash: freshHash,
                  salt: freshSalt,
                  createdAt: DateTime.now(),
                  isOtpVerified: true,
                  lastLoginAt: DateTime.now(),
                  authProvider: 'email',
                );
          db[trimmedEmail] = recoveredUser.toJson();
          await storage.saveUsersDatabase(db);
        } else {
          recoveredCloud = null;
        }
      } catch (e) {
        debugPrint('Cloud recovery notice: $e');
        recoveredCloud = null;
      }
    }

    if (!db.containsKey(trimmedEmail)) {
      await storage.incrementLoginAttempts();
      await storage.applyProgressiveLockout();
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Account not found. Please create an account.',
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

    final computedHash = await _hashPassword(password, targetUser.salt);
    final legacyHash = _legacyHashPassword(password, targetUser.salt);
    if (computedHash != targetUser.passwordHash &&
        legacyHash != targetUser.passwordHash) {
      await storage.incrementLoginAttempts();
      await storage.applyProgressiveLockout();
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Password does not match our records',
      );
      return false;
    }

    // Login successful — reset rate limiting
    await storage.resetLoginAttempts();

    // Transparently upgrade to key-stretched hash
    final updatedUser = targetUser.copyWith(
      passwordHash: computedHash,
      lastLoginAt: DateTime.now(),
    );
    db[trimmedEmail] = updatedUser.toJson();
    await storage.saveUsersDatabase(db);
    // Session first: all progress writes below must land on the account's
    // scoped keys, not on the guest keys.
    await storage.saveActiveSessionUserEmail(trimmedEmail);
    await storage.saveSessionLastActive(DateTime.now());
    await storage.saveHasCompletedAuthGate(true);
    await storage.saveHasSelectedStarterPet(true);
    await storage.saveHasSeenTutorial(true);
    // Persist the cloud ownership secret so future syncs work without the
    // password being re-entered.
    await storage.saveOwnerSecret(
      trimmedEmail,
      SecurityUtils.deriveOwnerSecret(trimmedEmail, password),
    );
    // Keep the profile's cloud identity aligned with the account.
    final signedInProfile = storage.loadProfile();
    if (signedInProfile.id != 'profile_$trimmedEmail') {
      await storage.saveProfile(
        signedInProfile.copyWith(id: 'profile_$trimmedEmail'),
      );
    }

    // Identity proven: only now apply any progress recovered from the cloud.
    if (recoveredCloud != null) {
      final profileMap = recoveredCloud['profile_data'] as Map<String, dynamic>;
      if (recoveredCloud['habits_data'] is List) {
        final habitsList = (recoveredCloud['habits_data'] as List)
            .map((x) => Habit.fromJson(x as Map<String, dynamic>))
            .toList();
        await storage.saveHabits(habitsList);
      }
      if (recoveredCloud['pet_data'] is Map<String, dynamic>) {
        final petObj = Pet.fromJson(
          recoveredCloud['pet_data'] as Map<String, dynamic>,
        );
        await storage.savePet(petObj);
      }
      await storage.saveProfile(UserProfile.fromJson(profileMap));
    }

    _reloadProvidersFromStorage();

    state = AuthState(user: updatedUser, isLoading: false);
    return true;
  }

  static const int _maxOtpRequestsPerHour = 5;
  static const Duration _minOtpRequestInterval = Duration(seconds: 60);
  static final Map<String, List<DateTime>> _otpRequestTimestamps = {};

  /// Check OTP hourly limit - max 5 requests per email per hour.
  static bool _isOtpRateLimited(String email) {
    return _pruneOtpTimestamps(email).length >= _maxOtpRequestsPerHour;
  }

  /// Unauthenticated surface (sign-up): at least 60 seconds between two
  /// sends for the same email - email-bombing protection.
  static bool _isOtpRequestTooFast(String email) {
    final timestamps = _pruneOtpTimestamps(email);
    if (timestamps.isEmpty) return false;
    return DateTime.now().difference(timestamps.last) < _minOtpRequestInterval;
  }

  static List<DateTime> _pruneOtpTimestamps(String email) {
    final now = DateTime.now();
    final timestamps = _otpRequestTimestamps[email] ?? [];
    // Remove timestamps older than 1 hour
    timestamps.removeWhere((t) => now.difference(t).inHours >= 1);
    _otpRequestTimestamps[email] = timestamps;
    return timestamps;
  }

  static void _recordOtpRequest(String email) {
    _otpRequestTimestamps[email] = [
      ...(_otpRequestTimestamps[email] ?? []),
      DateTime.now(),
    ];
  }

  @visibleForTesting
  static void resetOtpCadence() {
    _otpRequestTimestamps.clear();
  }

  /// Re-syncs habits/pet/profile providers from local storage after an auth
  /// event (restore, login, sign-out, guest entry). [clearHabits] is used
  /// when the habit list must not carry over from the previous scope.
  void _reloadProvidersFromStorage({bool clearHabits = false}) {
    final storage = ref.read(storageServiceProvider);
    ref
        .read(habitsProvider.notifier)
        .reload(clearHabits ? [] : storage.loadHabits());
    ref.read(petProvider.notifier).reload(storage.loadPet());
    ref.read(profileProvider.notifier).reload(storage.loadProfile());
  }

  /// Request 6-digit OTP code to create a brand new account.
  /// Returns true if OTP was generated and email sent, false on error.
  Future<bool> generateRegistrationOtp({
    required String email,
    required String password,
    required String name,
    required bool acceptedPrivacyPolicy,
    bool isResend = false,
  }) async {
    final trimmedEmail = email.trim().toLowerCase();
    final trimmedName = name.trim().isNotEmpty ? name.trim() : 'Adventurer';

    if (trimmedEmail.isEmpty || !trimmedEmail.contains('@')) {
      state = state.copyWith(
        errorMessage: 'Please provide a valid email address',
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
    final complexityError = validatePasswordComplexity(password);
    if (complexityError != null) {
      state = state.copyWith(errorMessage: complexityError);
      return false;
    }
    if (!acceptedPrivacyPolicy) {
      state = state.copyWith(
        errorMessage: 'Please accept the Terms of Service & Privacy Policy',
      );
      return false;
    }

    final storage = ref.read(storageServiceProvider);
    final db = storage.loadUsersDatabase();

    // Accurate feedback ("already registered") wins over the generic
    // cadence message for a known email.
    if (db.containsKey(trimmedEmail)) {
      state = state.copyWith(
        errorMessage:
            'An account with this email already exists. Please sign in.',
      );
      return false;
    }

    if (_isOtpRateLimited(trimmedEmail) ||
        (!isResend && _isOtpRequestTooFast(trimmedEmail))) {
      state = state.copyWith(
        errorMessage: 'Too many verification requests. Please wait a minute and try again.',
      );
      return false;
    }

    // Generate cryptographically secure 6-digit OTP
    final code = _generateSecureOtp();
    final expiresAt = DateTime.now().add(const Duration(minutes: 5));

    final salt = _generateSalt();
    final hash = await _hashPassword(password, salt);

    await storage.savePendingOtp({
      'email': trimmedEmail,
      'name': trimmedName,
      'passwordHash': hash,
      'salt': salt,
      // Derived while the plaintext password is available; persisted on
      // successful verification so the account can claim its cloud rows.
      'ownerSecret': SecurityUtils.deriveOwnerSecret(trimmedEmail, password),
      'code': code,
      'codeHash': SecurityUtils.hashSha256(code),
      'expiresAt': expiresAt.toIso8601String(),
      'attempts': 0,
    });

    // Dispatch real email via Brevo v3 transactional service
    final emailSent = await EmailService.sendOtpEmail(
      toEmail: trimmedEmail,
      recipientName: trimmedName,
      otpCode: code,
    );
    if (!emailSent) {
      debugPrint(
        'EmailService warning: OTP email dispatch failed or was delayed for $trimmedEmail',
      );
    }

    _recordOtpRequest(trimmedEmail);
    state = state.copyWith(clearError: true);
    return true;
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
    final correctCodeHash =
        pending['codeHash'] as String? ??
        (correctCode != null ? SecurityUtils.hashSha256(correctCode) : null);
    final inputHash = SecurityUtils.hashSha256(inputCode.trim());
    final expiresAtStr = pending['expiresAt'] as String?;
    final expiresAt = expiresAtStr != null
        ? DateTime.parse(expiresAtStr)
        : DateTime.now();
    final attempts = (pending['attempts'] as int?) ?? 0;

    if (DateTime.now().isAfter(expiresAt)) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Verification code expired. Please request a new code.',
      );
      return false;
    }

    if (attempts >= 5) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Too many failed attempts. Please request a new code.',
      );
      return false;
    }

    final isMatch =
        correctCodeHash != null &&
        SecurityUtils.constantTimeEquals(inputHash, correctCodeHash);

    if (!isMatch) {
      final newAttempts = attempts + 1;
      pending['attempts'] = newAttempts;
      await storage.savePendingOtp(pending);
      final remaining = (5 - newAttempts).clamp(0, 5);
      state = state.copyWith(
        isLoading: false,
        errorMessage: remaining > 0
            ? 'Invalid 6-digit code. $remaining attempt${remaining == 1 ? '' : 's'} remaining.'
            : 'Too many incorrect attempts. Please request a fresh code.',
      );
      return false;
    }

    // Code matches: complete signup
    final trimmedEmail = pending['email'] as String;
    final trimmedName = pending['name'] as String;
    final salt = pending['salt'] as String? ?? _generateSalt();
    final hash =
        pending['passwordHash'] as String? ??
        (pending['password'] != null
            ? await _hashPassword(pending['password'] as String, salt)
            : '');

    final db = storage.loadUsersDatabase();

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
    await storage.saveHasSelectedStarterPet(true);
    await storage.saveHasSeenTutorial(true);
    await storage.saveHasSelectedStarterPet(true);
    await storage.saveHasSeenTutorial(true);
    await storage.savePendingOtp(null);
    final pendingSecret = pending['ownerSecret'] as String?;
    if (pendingSecret != null) {
      await storage.saveOwnerSecret(trimmedEmail, pendingSecret);
    }

    // Carry over progress made as a guest; brand-new users start clean.
    final migrated = await storage.migrateGuestDataTo(trimmedEmail);
    if (migrated) {
      final migratedProfile = storage.loadProfile();
      await storage.saveProfile(
        migratedProfile.copyWith(
          id: 'profile_$trimmedEmail',
          username: migratedProfile.username == 'Pathfinder'
              ? trimmedName
              : migratedProfile.username,
        ),
      );
    } else {
      await storage.initCleanUserData(trimmedEmail, trimmedName);
    }

    _reloadProvidersFromStorage(clearHabits: true);

    final currentPet = ref.read(petProvider);
    final currentProf = ref.read(profileProvider);
    final profileToBackup = currentProf.copyWith(id: 'profile_$trimmedEmail');
    await ref
        .read(syncServiceProvider)
        .backupUserData(
          profile: profileToBackup,
          pet: currentPet,
          habits: [],
          authData: newUser.toJson()
            ..remove('passwordHash')
            ..remove('salt'),
        )
        .catchError((_) => false);

    ref.read(syncServiceProvider).syncUpstream(
      profile: profileToBackup,
      pet: currentPet,
    ).catchError((_) {});

    state = AuthState(user: newUser, isLoading: false);
    return true;
  }

  /// Sign in or register seamlessly using Google account identity
  Future<bool> signInWithGoogle({
    required String googleEmail,
    required String googleDisplayName,
  }) async {
    final cleanEmail = googleEmail.trim().toLowerCase();
    final cleanName = googleDisplayName.trim().isNotEmpty
        ? googleDisplayName.trim()
        : 'Google Adventurer';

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
    Map<String, dynamic>? cloudData;

    if (isExisting) {
      targetUser = AuthUser.fromJson(db[cleanEmail]!)
          .copyWith(lastLoginAt: DateTime.now(), displayName: cleanName);
    } else {
      // Restore only when this device still holds the account's cloud
      // ownership secret. Google accounts have no password from which the
      // secret could be re-derived, so a device without the stored secret
      // starts fresh rather than silently claiming someone else's backup.
      final storedSecret = await storage.loadOwnerSecret(cleanEmail);
      if (storedSecret != null) {
        try {
          cloudData = await ref
              .read(syncServiceProvider)
              .restoreUserData('profile_$cleanEmail', storedSecret);
        } catch (e) {
          debugPrint('Google Sign-In cloud restore notice: $e');
        }
      }

      final hasCloudProfile =
          cloudData != null &&
          cloudData['profile_data'] is Map<String, dynamic>;
      if (hasCloudProfile) {
        final profileMap = cloudData['profile_data'] as Map<String, dynamic>;
        final authRecord = profileMap['auth_record'] as Map<String, dynamic>?;
        if (authRecord != null) {
          targetUser = AuthUser.fromJson(authRecord)
              .copyWith(lastLoginAt: DateTime.now(), displayName: cleanName);
        } else {
          targetUser = AuthUser(
            id: 'usr_$cleanEmail',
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
        }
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
      }
    }

    db[cleanEmail] = targetUser.toJson();
    await storage.saveUsersDatabase(db);
    // Session first, then every progress write below goes to account keys.
    await storage.saveActiveSessionUserEmail(cleanEmail);
    await storage.saveSessionLastActive(DateTime.now());
    await storage.saveHasCompletedAuthGate(true);
    await storage.saveHasSelectedStarterPet(true);
    await storage.saveHasSeenTutorial(true);
    if (await storage.loadOwnerSecret(cleanEmail) == null) {
      await storage.saveOwnerSecret(
        cleanEmail,
        SecurityUtils.randomOwnerSecret(),
      );
    }
    final signedInGoogleProfile = storage.loadProfile();
    if (signedInGoogleProfile.id != 'profile_$cleanEmail') {
      await storage.saveProfile(
        signedInGoogleProfile.copyWith(id: 'profile_$cleanEmail'),
      );
    }

    if (!isExisting) {
      if (cloudData != null &&
          cloudData['profile_data'] is Map<String, dynamic>) {
        final profileMap = cloudData['profile_data'] as Map<String, dynamic>;
        if (cloudData['habits_data'] is List) {
          final habitsList = (cloudData['habits_data'] as List)
              .map((x) => Habit.fromJson(x as Map<String, dynamic>))
              .toList();
          await storage.saveHabits(habitsList);
        }
        if (cloudData['pet_data'] is Map<String, dynamic>) {
          final petObj = Pet.fromJson(
            cloudData['pet_data'] as Map<String, dynamic>,
          );
          await storage.savePet(petObj);
        }
        await storage.saveProfile(UserProfile.fromJson(profileMap));
      } else {
        // First Google sign-in: carry over guest progress when present.
        final migrated = await storage.migrateGuestDataTo(cleanEmail);
        if (migrated) {
          final migratedProfile = storage.loadProfile();
          await storage.saveProfile(
            migratedProfile.copyWith(
              id: 'profile_$cleanEmail',
              username: migratedProfile.username == 'Pathfinder'
                  ? cleanName
                  : migratedProfile.username,
            ),
          );
        } else {
          await storage.initCleanUserData(cleanEmail, cleanName);
        }
      }
    }

    // Reload active Riverpod state with user's data
    _reloadProvidersFromStorage();

    final petNow = ref.read(petProvider);
    final profNow = ref.read(profileProvider).copyWith(id: 'profile_$cleanEmail');
    final habitsNow = ref.read(habitsProvider);
    await ref
        .read(syncServiceProvider)
        .backupUserData(
          profile: profNow,
          pet: petNow,
          habits: habitsNow,
          authData: targetUser.toJson()
            ..remove('passwordHash')
            ..remove('salt'),
        )
        .catchError((_) => false);

    ref.read(syncServiceProvider).syncUpstream(
      profile: profNow,
      pet: petNow,
    ).catchError((_) {});

    state = AuthState(user: targetUser, isLoading: false);
    return true;
  }

  Future<bool> signUpWithEmail(
    String email,
    String password,
    String name, {
    required bool acceptedPrivacyPolicy,
  }) async {
    // Generates OTP, stores it in pending, sends email — does NOT auto-verify.
    // The caller must then call verifyOtpAndCompleteSignUp with the user-entered code.
    final result = await generateRegistrationOtp(
      email: email,
      password: password,
      name: name,
      acceptedPrivacyPolicy: acceptedPrivacyPolicy,
    );
    return result;
  }

  /// Request 6-digit OTP to change password.
  /// Returns true if OTP was sent, false on error.
  Future<bool> generatePasswordChangeOtp({
    required String currentPassword,
    required String newPassword,
  }) async {
    final currentUser = state.user;
    if (currentUser == null || currentUser.isGuest) {
      state = state.copyWith(
        errorMessage: 'Sign in to an account to change password',
      );
      return false;
    }
    if (currentUser.authProvider == 'google') {
      state = state.copyWith(
        errorMessage: 'Google accounts cannot change password directly',
      );
      return false;
    }
    final complexityError = validatePasswordComplexity(newPassword);
    if (complexityError != null) {
      state = state.copyWith(errorMessage: complexityError);
      return false;
    }

    if (_isOtpRateLimited(currentUser.email)) {
      state = state.copyWith(
        errorMessage: 'Too many verification requests. Please wait a minute and try again.',
      );
      return false;
    }

    final storage = ref.read(storageServiceProvider);
    final db = storage.loadUsersDatabase();
    final userRecord = db[currentUser.email.toLowerCase()];

    if (userRecord == null) {
      state = state.copyWith(
        errorMessage: 'Account record not found in database',
      );
      return false;
    }

    final currentRecordUser = AuthUser.fromJson(userRecord);
    final currentHash = await _hashPassword(
      currentPassword,
      currentRecordUser.salt,
    );
    final currentLegacyHash = _legacyHashPassword(
      currentPassword,
      currentRecordUser.salt,
    );

    if (currentHash != currentRecordUser.passwordHash &&
        currentLegacyHash != currentRecordUser.passwordHash) {
      state = state.copyWith(errorMessage: 'Current password is incorrect');
      return false;
    }

    // Generate cryptographically secure 6-digit OTP code for password change
    final code = _generateSecureOtp();
    final expiresAt = DateTime.now().add(const Duration(minutes: 5));

    final newSalt = _generateSalt();
    final newHash = await _hashPassword(newPassword, newSalt);

    await storage.savePendingOtp({
      'type': 'change_password',
      'email': currentUser.email,
      'newPasswordHash': newHash,
      'newSalt': newSalt,
      // The cloud ownership secret is password-derived - re-derive it so the
      // account keeps access to its backup and leaderboard row. The previous
      // secret is included so the server can rotate the stored hash.
      'ownerSecret': SecurityUtils.deriveOwnerSecret(
        currentUser.email,
        newPassword,
      ),
      'previousOwnerSecret': SecurityUtils.deriveOwnerSecret(
        currentUser.email,
        currentPassword,
      ),
      'code': code,
      'codeHash': SecurityUtils.hashSha256(code),
      'expiresAt': expiresAt.toIso8601String(),
      'attempts': 0,
    });

    EmailService.sendOtpEmail(
      toEmail: currentUser.email,
      recipientName: currentUser.displayName,
      otpCode: code,
      reason: OtpReason.changePassword,
    ).catchError((e) {
      debugPrint('OTP email error: $e');
      return true;
    });

    _recordOtpRequest(currentUser.email);
    state = state.copyWith(clearError: true);
    return true;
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
    final correctCodeHash =
        pending['codeHash'] as String? ??
        (correctCode != null ? SecurityUtils.hashSha256(correctCode) : null);
    final inputHash = SecurityUtils.hashSha256(inputCode.trim());
    final expiresAtStr = pending['expiresAt'] as String?;
    final expiresAt = expiresAtStr != null
        ? DateTime.parse(expiresAtStr)
        : DateTime.now();
    final attempts = (pending['attempts'] as int?) ?? 0;

    if (DateTime.now().isAfter(expiresAt)) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Verification code expired. Please request a new code.',
      );
      return false;
    }

    if (attempts >= 5) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Too many failed attempts. Please request a new code.',
      );
      return false;
    }

    final isMatch =
        correctCodeHash != null &&
        SecurityUtils.constantTimeEquals(inputHash, correctCodeHash);

    if (!isMatch) {
      final newAttempts = attempts + 1;
      pending['attempts'] = newAttempts;
      await storage.savePendingOtp(pending);
      final remaining = (5 - newAttempts).clamp(0, 5);
      state = state.copyWith(
        isLoading: false,
        errorMessage: remaining > 0
            ? 'Invalid 6-digit code. $remaining attempt${remaining == 1 ? '' : 's'} remaining.'
            : 'Too many incorrect attempts. Please request a fresh code.',
      );
      return false;
    }

    final email = pending['email'] as String;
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
    final newSalt = pending['newSalt'] as String? ?? _generateSalt();
    final newHash =
        pending['newPasswordHash'] as String? ??
        (pending['newPassword'] != null
            ? await _hashPassword(pending['newPassword'] as String, newSalt)
            : '');

    final updatedUser = currentRecordUser.copyWith(
      passwordHash: newHash,
      salt: newSalt,
      lastLoginAt: DateTime.now(),
    );

    db[email.toLowerCase()] = updatedUser.toJson();
    await storage.saveUsersDatabase(db);
    await storage.savePendingOtp(null);
    final newOwnerSecret = pending['ownerSecret'] as String?;
    if (newOwnerSecret != null) {
      await storage.saveOwnerSecret(email.toLowerCase(), newOwnerSecret);
      final previousSecret = pending['previousOwnerSecret'] as String?;
      if (previousSecret != null) {
        ref
            .read(syncServiceProvider)
            .rotateOwnerSecret(
              'profile_$email',
              previousSecret,
              newOwnerSecret,
            );
      }
    }

    state = state.copyWith(
      user: updatedUser,
      isLoading: false,
      clearError: true,
    );
    return true;
  }

  /// Request 6-digit OTP for permanent account deletion.
  /// Returns true if OTP was sent, false on error.
  Future<bool> generateDeleteAccountOtp() async {
    final currentUser = state.user;
    if (currentUser == null || currentUser.isGuest) {
      state = state.copyWith(
        errorMessage: 'Sign in to an account to delete it',
      );
      return false;
    }

    if (_isOtpRateLimited(currentUser.email)) {
      state = state.copyWith(
        errorMessage: 'Too many verification requests. Please wait a minute and try again.',
      );
      return false;
    }

    final storage = ref.read(storageServiceProvider);

    // Generate cryptographically secure 6-digit OTP code for account deletion
    final code = _generateSecureOtp();
    final expiresAt = DateTime.now().add(const Duration(minutes: 5));

    await storage.savePendingOtp({
      'type': 'delete_account',
      'email': currentUser.email,
      'code': code,
      'codeHash': SecurityUtils.hashSha256(code),
      'expiresAt': expiresAt.toIso8601String(),
      'attempts': 0,
    });

    EmailService.sendOtpEmail(
      toEmail: currentUser.email,
      recipientName: currentUser.displayName,
      otpCode: code,
      reason: OtpReason.deleteAccount,
    ).catchError((e) {
      debugPrint('OTP email error: $e');
      return true;
    });

    _recordOtpRequest(currentUser.email);
    state = state.copyWith(clearError: true);
    return true;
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
    final correctCodeHash =
        pending['codeHash'] as String? ??
        (correctCode != null ? SecurityUtils.hashSha256(correctCode) : null);
    final inputHash = SecurityUtils.hashSha256(inputCode.trim());
    final expiresAtStr = pending['expiresAt'] as String?;
    final expiresAt = expiresAtStr != null
        ? DateTime.parse(expiresAtStr)
        : DateTime.now();
    final attempts = (pending['attempts'] as int?) ?? 0;

    if (DateTime.now().isAfter(expiresAt)) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Verification code expired. Please request a new code.',
      );
      return false;
    }

    if (attempts >= 5) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Too many failed attempts. Please request a new code.',
      );
      return false;
    }

    final isMatch =
        correctCodeHash != null &&
        SecurityUtils.constantTimeEquals(inputHash, correctCodeHash);

    if (!isMatch) {
      final newAttempts = attempts + 1;
      pending['attempts'] = newAttempts;
      await storage.savePendingOtp(pending);
      final remaining = (5 - newAttempts).clamp(0, 5);
      state = state.copyWith(
        isLoading: false,
        errorMessage: remaining > 0
            ? 'Invalid 6-digit code. $remaining attempt${remaining == 1 ? '' : 's'} remaining.'
            : 'Too many incorrect attempts. Please request a fresh code.',
      );
      return false;
    }

    final email = pending['email'] as String;
    final cleanEmail = email.toLowerCase().trim();
    final db = storage.loadUsersDatabase();
    db.remove(cleanEmail);
    await storage.saveUsersDatabase(db);

    // Remove the account's cloud rows while the identity is still known.
    final ownerSecret = await storage.loadOwnerSecret(cleanEmail);
    final cloudProfileId = storage.loadProfile().id;
    if (ownerSecret != null) {
      ref
          .read(syncServiceProvider)
          .deleteCloudData(cloudProfileId, ownerSecret);
    }

    // Scoped local wipe: progress, guest leftovers, session, OTP, credentials.
    await storage.deleteAccountData(cleanEmail);

    _reloadProvidersFromStorage(clearHabits: true);

    final guestUser = AuthUser(
      id: 'guest_default',
      email: '',
      displayName: 'Adventurer',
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
    final success = await generatePasswordChangeOtp(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
    if (!success) return false;
    // User must now enter the OTP code via verifyOtpAndChangePassword
    return true;
  }

  /// Reset password for an email account
  Future<bool> resetPasswordForEmail({
    required String email,
    required String newPassword,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final trimmedEmail = email.toLowerCase().trim();
    final complexityError = validatePasswordComplexity(newPassword);
    if (complexityError != null) {
      state = state.copyWith(isLoading: false, errorMessage: complexityError);
      return false;
    }

    final storage = ref.read(storageServiceProvider);
    final db = storage.loadUsersDatabase();
    if (!db.containsKey(trimmedEmail)) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Account not found for $trimmedEmail.',
      );
      return false;
    }

    final userRecord = db[trimmedEmail]!;
    final targetUser = AuthUser.fromJson(userRecord);
    if (targetUser.authProvider == 'google') {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Google accounts cannot be reset via password.',
      );
      return false;
    }

    final newSalt = _generateSalt();
    final newHash = await _hashPassword(newPassword, newSalt);
    final updated = targetUser.copyWith(
      passwordHash: newHash,
      salt: newSalt,
      lastLoginAt: DateTime.now(),
    );

    db[trimmedEmail] = updated.toJson();
    await storage.saveUsersDatabase(db);
    state = state.copyWith(isLoading: false, clearError: true);
    return true;
  }

  Future<void> continueAsGuest() async {
    state = state.copyWith(isLoading: true, clearError: true);
    await Future.delayed(const Duration(milliseconds: 150));

    final storage = ref.read(storageServiceProvider);
    await storage.saveActiveSessionUserEmail(null);
    await storage.saveSessionLastActive(null);
    await storage.saveHasCompletedAuthGate(true);

    _reloadProvidersFromStorage();

    final guestUser = AuthUser(
      id: 'guest_default',
      email: '',
      displayName: 'Adventurer',
      isGuest: true,
      createdAt: DateTime.now(),
    );

    state = AuthState(user: guestUser, isLoading: false);
  }

  Future<void> signOut() async {
    final storage = ref.read(storageServiceProvider);
    await storage.saveActiveSessionUserEmail(null);
    await storage.saveSessionLastActive(null);

    _reloadProvidersFromStorage();

    final guestUser = AuthUser(
      id: 'guest_default',
      email: '',
      displayName: 'Adventurer',
      isGuest: true,
      createdAt: DateTime.now(),
    );
    state = AuthState(user: guestUser, isLoading: false);
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
