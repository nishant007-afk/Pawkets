import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Encrypted storage for sensitive data (passwords, salts, OTP, user DB).
/// Uses Android Keystore / iOS Keychain via flutter_secure_storage.
class SecureStorageService {
  static const String _usersDbKey = 'pawkets_users_db';
  static const String _activeSessionKey = 'pawkets_active_session';
  static const String _sessionLastActiveKey = 'pawkets_session_last_active';
  static const String _pendingOtpKey = 'pawkets_pending_otp';
  static const String _loginAttemptsKey = 'pawkets_login_attempts';
  static const String _lockoutUntilKey = 'pawkets_lockout_until';

  final FlutterSecureStorage _storage;

  SecureStorageService({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(
              encryptedSharedPreferences: true,
              resetOnError: true,
            ),
          );

  // ── Users Database ──────────────────────────────────────────────────────

  Future<Map<String, Map<String, dynamic>>> loadUsersDatabase() async {
    try {
      final raw = await _storage.read(key: _usersDbKey);
      if (raw == null || raw.isEmpty) return {};
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final result = <String, Map<String, dynamic>>{};
      decoded.forEach((key, val) {
        if (val is Map<String, dynamic>) {
          result[key.toLowerCase()] = val;
        }
      });
      return result;
    } catch (e) {
      return {};
    }
  }

  Future<void> saveUsersDatabase(Map<String, Map<String, dynamic>> db) async {
    try {
      final encoded = jsonEncode(db);
      await _storage.write(key: _usersDbKey, value: encoded);
    } catch (_) {}
  }

  /// Removes one account's credentials from the encrypted users database
  /// together with its cloud ownership secret.
  Future<void> removeUserCredentials(String email) async {
    try {
      final db = await loadUsersDatabase();
      final key = email.toLowerCase().trim();
      if (db.remove(key) != null) {
        await saveUsersDatabase(db);
      }
      await removeOwnerSecret(key);
    } catch (_) {}
  }

  // ── Cloud ownership secret ──────────────────────────────────────────────

  static const String _ownerSecretPrefix = 'pawkets_owner_secret_';

  Future<void> saveOwnerSecret(String email, String secret) async {
    try {
      final key = '$_ownerSecretPrefix${email.toLowerCase().trim()}';
      await _storage.write(key: key, value: secret);
    } catch (_) {}
  }

  Future<String?> loadOwnerSecret(String email) async {
    try {
      final key = '$_ownerSecretPrefix${email.toLowerCase().trim()}';
      final raw = await _storage.read(key: key);
      return (raw == null || raw.isEmpty) ? null : raw;
    } catch (_) {
      return null;
    }
  }

  Future<void> removeOwnerSecret(String email) async {
    try {
      final key = '$_ownerSecretPrefix${email.toLowerCase().trim()}';
      await _storage.delete(key: key);
    } catch (_) {}
  }

  // ── Active Session ──────────────────────────────────────────────────────

  Future<String?> loadActiveSessionUserEmail() async {
    try {
      return await _storage.read(key: _activeSessionKey);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveActiveSessionUserEmail(String? email) async {
    try {
      if (email == null || email.isEmpty) {
        await _storage.delete(key: _activeSessionKey);
      } else {
        await _storage.write(
          key: _activeSessionKey,
          value: email.toLowerCase().trim(),
        );
      }
    } catch (_) {}
  }

  // ── Session Last Active ─────────────────────────────────────────────────

  Future<DateTime?> loadSessionLastActive() async {
    try {
      final raw = await _storage.read(key: _sessionLastActiveKey);
      if (raw == null || raw.isEmpty) return null;
      return DateTime.parse(raw);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveSessionLastActive(DateTime? time) async {
    try {
      if (time == null) {
        await _storage.delete(key: _sessionLastActiveKey);
      } else {
        await _storage.write(
          key: _sessionLastActiveKey,
          value: time.toIso8601String(),
        );
      }
    } catch (_) {}
  }

  // ── Pending OTP ─────────────────────────────────────────────────────────

  Future<Map<String, dynamic>?> loadPendingOtp() async {
    try {
      final raw = await _storage.read(key: _pendingOtpKey);
      if (raw == null || raw.isEmpty) return null;
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<void> savePendingOtp(Map<String, dynamic>? data) async {
    try {
      if (data == null) {
        await _storage.delete(key: _pendingOtpKey);
      } else {
        await _storage.write(key: _pendingOtpKey, value: jsonEncode(data));
      }
    } catch (_) {}
  }

  // ── Login Rate Limiting ─────────────────────────────────────────────────

  Future<int> loadLoginAttempts() async {
    final raw = await _storage.read(key: _loginAttemptsKey);
    return int.tryParse(raw ?? '0') ?? 0;
  }

  Future<void> saveLoginAttempts(int count) async {
    await _storage.write(key: _loginAttemptsKey, value: count.toString());
  }

  Future<void> incrementLoginAttempts() async {
    final current = await loadLoginAttempts();
    await saveLoginAttempts(current + 1);
  }

  Future<void> resetLoginAttempts() async {
    await saveLoginAttempts(0);
    await _storage.delete(key: _lockoutUntilKey);
  }

  Future<DateTime?> loadLockoutUntil() async {
    final raw = await _storage.read(key: _lockoutUntilKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return DateTime.parse(raw);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveLockoutUntil(DateTime time) async {
    await _storage.write(key: _lockoutUntilKey, value: time.toIso8601String());
  }

  /// Check if currently locked out. Returns remaining lockout duration or null.
  Future<Duration?> remainingLockout() async {
    final lockoutUntil = await loadLockoutUntil();
    if (lockoutUntil == null) return null;
    final now = DateTime.now();
    if (now.isAfter(lockoutUntil)) {
      await resetLoginAttempts();
      return null;
    }
    return lockoutUntil.difference(now);
  }

  /// Apply progressive lockout based on failed attempt count.
  /// Returns the lockout duration applied (null = no lockout).
  Future<Duration?> applyProgressiveLockout() async {
    final attempts = await loadLoginAttempts();
    Duration? lockoutDuration;

    if (attempts >= 10) {
      lockoutDuration = const Duration(hours: 1);
    } else if (attempts >= 5) {
      lockoutDuration = const Duration(minutes: 5);
    } else if (attempts >= 3) {
      lockoutDuration = const Duration(seconds: 30);
    }

    if (lockoutDuration != null) {
      await saveLockoutUntil(DateTime.now().add(lockoutDuration));
    }
    return lockoutDuration;
  }

  // ── OTP Request Rate Limiting ───────────────────────────────────────────

  static const String _otpTimestampsPrefix = 'pawkets_otp_req_';

  Future<List<DateTime>> loadOtpRequestTimestamps(String email) async {
    final key = '$_otpTimestampsPrefix${email.toLowerCase().trim()}';
    final raw = await _storage.read(key: key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list.map((e) => DateTime.parse(e as String)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> recordOtpRequestTimestamp(String email) async {
    final key = '$_otpTimestampsPrefix${email.toLowerCase().trim()}';
    final timestamps = await loadOtpRequestTimestamps(email);
    final now = DateTime.now();
    timestamps.removeWhere((t) => now.difference(t).inHours >= 1);
    timestamps.add(now);
    await _storage.write(
      key: key,
      value: jsonEncode(timestamps.map((t) => t.toIso8601String()).toList()),
    );
  }

  // ── Cleanup ─────────────────────────────────────────────────────────────

  Future<void> clearAll() async {
    await _storage.deleteAll();
  }
}
