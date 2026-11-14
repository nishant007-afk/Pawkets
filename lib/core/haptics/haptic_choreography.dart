import 'package:flutter/services.dart';

/// Multi-tier haptic choreography per the blueprint.
/// Each tier maps to a specific interaction type.
class HapticChoreography {
  HapticChoreography._();

  /// Light impact: tapping tabs, filtering pills, toggling switches
  static void lightImpact() {
    HapticFeedback.lightImpact();
  }

  /// Medium impact: dragging reorder handles, swipe-to-complete threshold
  static void mediumImpact() {
    HapticFeedback.mediumImpact();
  }

  /// Heavy impact: error states, critical actions
  static void heavyImpact() {
    HapticFeedback.heavyImpact();
  }

  /// Success pattern: triple-beat (light → light → medium)
  /// Used for: daily habit completion, pet level-up
  static Future<void> successPattern() async {
    HapticFeedback.lightImpact();
    await Future.delayed(const Duration(milliseconds: 80));
    HapticFeedback.lightImpact();
    await Future.delayed(const Duration(milliseconds: 80));
    HapticFeedback.mediumImpact();
  }

  /// Error pattern: rapid double heavy notch
  /// Used for: network error, input validation failure
  static Future<void> errorPattern() async {
    HapticFeedback.heavyImpact();
    await Future.delayed(const Duration(milliseconds: 60));
    HapticFeedback.heavyImpact();
  }

  /// Selection click: for picker/segmented control changes
  static void selectionClick() {
    HapticFeedback.selectionClick();
  }
}
