import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// Centralized security validation, sanitization, and cryptographic helpers.
class SecurityUtils {
  SecurityUtils._();

  static final RegExp _emailRegExp = RegExp(
    r"^[a-zA-Z0-9.!#$%&'*+/=?^_`{|}~-]+@[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?(?:\.[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?)+$",
  );

  /// Strips harmful control characters (null bytes, ASCII 0-31 except space/newline),
  /// trims, and clamps to [maxLength] characters.
  static String sanitizeText(String? input, {int maxLength = 100}) {
    if (input == null) return '';
    // Strip null bytes and non-printable control characters
    var cleaned = input.replaceAll(
      RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]'),
      '',
    );
    cleaned = cleaned.trim();
    if (cleaned.length > maxLength) {
      cleaned = cleaned.substring(0, maxLength);
    }
    return cleaned;
  }

  /// Strict email format validation complying with standard email conventions.
  static bool isValidEmail(String? email) {
    if (email == null) return false;
    final trimmed = email.trim();
    if (trimmed.isEmpty || trimmed.length > 254) return false;
    return _emailRegExp.hasMatch(trimmed);
  }

  /// Constant-time string comparison to prevent timing attacks.
  static bool constantTimeEquals(String? a, String? b) {
    if (a == null || b == null) return false;
    if (a.length != b.length) return false;
    var result = 0;
    for (var i = 0; i < a.length; i++) {
      result |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return result == 0;
  }

  /// Cryptographic SHA-256 hash helper.
  static String hashSha256(String input) {
    final bytes = utf8.encode(input);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  /// Deterministic per-account cloud ownership secret.
  ///
  /// Derived from the password so any device that can prove the password can
  /// claim the account's cloud rows (backups, leaderboard). The server only
  /// ever stores a bcrypt hash of this value, so it never learns the password
  /// and a leaked database dump cannot be reversed without bcrypt work.
  static String deriveOwnerSecret(String email, String password) {
    final cleanEmail = email.trim().toLowerCase();
    return hashSha256('pawkets.owner.v1|$cleanEmail|$password');
  }

  /// Random ownership secret for accounts without a password (Google sign-in).
  /// Stored on device only; those accounts can restore their backup only from
  /// a device that still holds the secret.
  static String randomOwnerSecret() {
    final bytes = List<int>.generate(32, (_) => _secureRandom.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  static final _secureRandom = Random.secure();
}
