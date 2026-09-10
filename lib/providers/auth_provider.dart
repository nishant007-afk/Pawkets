import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../models/auth_user.dart';
import 'app_providers.dart';

class AuthState {
  final AuthUser? user;
  final bool isLoading;
  final String? errorMessage;

  const AuthState({
    this.user,
    this.isLoading = false,
    this.errorMessage,
  });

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
  @override
  AuthState build() {
    final storage = ref.watch(storageServiceProvider);
    final activeEmail = storage.loadActiveSessionUserEmail();

    if (activeEmail != null && activeEmail.isNotEmpty) {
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
      displayName: 'Adventurer',
      isGuest: true,
      createdAt: DateTime.now(),
    );
    return AuthState(user: defaultGuest, isLoading: false);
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
      state = state.copyWith(errorMessage: 'Please enter a valid email address');
      return false;
    }
    if (password.isEmpty) {
      state = state.copyWith(errorMessage: 'Please enter your password');
      return false;
    }

    state = state.copyWith(isLoading: true, clearError: true);
    await Future.delayed(const Duration(milliseconds: 300));

    final storage = ref.read(storageServiceProvider);
    final db = storage.loadUsersDatabase();

    final userRecord = db[trimmedEmail];
    if (userRecord == null) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Account not found. Please sign up or check your email.',
      );
      return false;
    }

    final storedUser = AuthUser.fromJson(userRecord);
    final inputHash = _hashPassword(password, storedUser.salt);

    // Verify credentials match exactly
    if (inputHash != storedUser.passwordHash) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Invalid credentials. Password does not match.',
      );
      return false;
    }

    // Credentials match: set active session and update user profile name
    await storage.saveActiveSessionUserEmail(trimmedEmail);
    await storage.saveHasCompletedAuthGate(true);
    state = AuthState(user: storedUser, isLoading: false);

    // Reload active Riverpod state with this user's stored data
    ref.read(habitsProvider.notifier).reload(storage.loadHabits());
    ref.read(petProvider.notifier).reload(storage.loadPet());
    ref.read(profileProvider.notifier).reload(storage.loadProfile());
    return true;
  }

  Future<bool> signUpWithEmail(
    String email,
    String password,
    String name, {
    required bool acceptedPrivacyPolicy,
  }) async {
    final trimmedEmail = email.trim().toLowerCase();
    final trimmedName = name.trim();

    if (trimmedName.isEmpty) {
      state = state.copyWith(errorMessage: 'Please enter your adventurer name');
      return false;
    }
    if (trimmedEmail.isEmpty || !trimmedEmail.contains('@')) {
      state = state.copyWith(errorMessage: 'Please enter a valid email address');
      return false;
    }
    if (password.length < 6) {
      state = state.copyWith(errorMessage: 'Password must be at least 6 characters');
      return false;
    }
    if (!acceptedPrivacyPolicy) {
      state = state.copyWith(errorMessage: 'Please accept the Terms of Service & Privacy Policy');
      return false;
    }

    state = state.copyWith(isLoading: true, clearError: true);
    await Future.delayed(const Duration(milliseconds: 300));

    final storage = ref.read(storageServiceProvider);
    final db = storage.loadUsersDatabase();

    if (db.containsKey(trimmedEmail)) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'An account with this email already exists. Please sign in.',
      );
      return false;
    }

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
    );

    db[trimmedEmail] = newUser.toJson();
    await storage.saveUsersDatabase(db);
    await storage.saveActiveSessionUserEmail(trimmedEmail);
    await storage.saveHasCompletedAuthGate(true);

    // Initialize fresh new-user progress (0 habits, Level 1 egg with 0 XP, 0 lifetime XP)
    await storage.initCleanUserData(trimmedEmail, trimmedName);

    // Reload active Riverpod state with the new user's clean data
    ref.read(habitsProvider.notifier).reload([]);
    ref.read(petProvider.notifier).reload(storage.loadPet());
    ref.read(profileProvider.notifier).reload(storage.loadProfile());

    state = AuthState(user: newUser, isLoading: false);
    return true;
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final currentUser = state.user;
    if (currentUser == null || currentUser.isGuest) {
      state = state.copyWith(errorMessage: 'Sign in to an account to change password');
      return false;
    }
    if (newPassword.length < 6) {
      state = state.copyWith(errorMessage: 'New password must be at least 6 characters');
      return false;
    }

    final storage = ref.read(storageServiceProvider);
    final db = storage.loadUsersDatabase();
    final userRecord = db[currentUser.email.toLowerCase()];

    if (userRecord == null) {
      state = state.copyWith(errorMessage: 'Account record not found in database');
      return false;
    }

    final currentRecordUser = AuthUser.fromJson(userRecord);
    final currentHash = _hashPassword(currentPassword, currentRecordUser.salt);

    // Verify current password matches
    if (currentHash != currentRecordUser.passwordHash) {
      state = state.copyWith(errorMessage: 'Current password is incorrect');
      return false;
    }

    // Generate new salt and hash for new password
    final newSalt = _generateSalt();
    final newHash = _hashPassword(newPassword, newSalt);

    final updatedUser = currentRecordUser.copyWith(
      passwordHash: newHash,
      salt: newSalt,
    );

    db[currentUser.email.toLowerCase()] = updatedUser.toJson();
    await storage.saveUsersDatabase(db);

    state = state.copyWith(user: updatedUser, clearError: true);
    return true;
  }

  Future<void> continueAsGuest() async {
    state = state.copyWith(isLoading: true, clearError: true);
    await Future.delayed(const Duration(milliseconds: 150));

    final storage = ref.read(storageServiceProvider);
    await storage.saveActiveSessionUserEmail(null);
    await storage.saveHasCompletedAuthGate(true);

    ref.read(habitsProvider.notifier).reload(storage.loadHabits());
    ref.read(petProvider.notifier).reload(storage.loadPet());
    ref.read(profileProvider.notifier).reload(storage.loadProfile());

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

    ref.read(habitsProvider.notifier).reload(storage.loadHabits());
    ref.read(petProvider.notifier).reload(storage.loadPet());
    ref.read(profileProvider.notifier).reload(storage.loadProfile());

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

final authProvider = NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);
