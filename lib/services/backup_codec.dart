import 'dart:convert';

import '../core/constants/game_constants.dart';
import '../models/habit.dart';
import '../models/pet.dart';
import '../models/user_profile.dart';

/// Result of parsing a pasted Pawkets backup. On failure [error] is set and
/// every data field is null - callers must never apply a partial restore.
class BackupParseResult {
  final List<Habit>? habits;
  final Pet? pet;
  final UserProfile? profile;
  final String? error;

  const BackupParseResult({this.habits, this.pet, this.profile, this.error});

  bool get isValid => error == null;
}

/// Validates and decodes the JSON produced by the profile export action.
class BackupCodec {
  BackupCodec._();

  static const int maxBackupChars = 500000;

  static BackupParseResult parse(String raw) {
    final text = raw.trim();
    if (text.isEmpty) {
      return const BackupParseResult(error: 'Please paste backup data');
    }
    if (text.length > maxBackupChars) {
      return const BackupParseResult(
        error: 'This text is too large to be a Pawkets backup.',
      );
    }

    try {
      final decoded = jsonDecode(text);
      if (decoded is! Map<String, dynamic>) {
        return const BackupParseResult(
          error: 'Invalid backup structure. Please check and try again.',
        );
      }

      final hasBlocks =
          decoded.containsKey('habits') ||
          decoded.containsKey('pet') ||
          decoded.containsKey('profile');
      if (!hasBlocks) {
        return const BackupParseResult(
          error: "This doesn't look like a Pawkets backup.",
        );
      }

      // Parse everything first; storage is only touched when the whole
      // backup is valid, so a corrupt file can never half-restore.
      List<Habit>? habits;
      if (decoded['habits'] is List) {
        habits = (decoded['habits'] as List)
            .map((q) => Habit.fromJson(q as Map<String, dynamic>))
            .toList();
        if (habits.length > GameConstants.maxHabits) {
          habits = habits.take(GameConstants.maxHabits).toList();
        }
      }
      Pet? pet;
      if (decoded['pet'] is Map<String, dynamic>) {
        pet = Pet.fromJson(decoded['pet'] as Map<String, dynamic>);
      }
      UserProfile? profile;
      if (decoded['profile'] is Map<String, dynamic>) {
        profile = UserProfile.fromJson(
          decoded['profile'] as Map<String, dynamic>,
        );
      }

      if (habits == null && pet == null && profile == null) {
        return const BackupParseResult(
          error: "This doesn't look like a Pawkets backup.",
        );
      }

      return BackupParseResult(habits: habits, pet: pet, profile: profile);
    } catch (_) {
      return const BackupParseResult(
        error: 'Invalid backup structure. Please check and try again.',
      );
    }
  }
}
