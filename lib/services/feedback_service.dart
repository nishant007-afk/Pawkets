import 'package:flutter/services.dart';

import '../core/haptics/haptic_choreography.dart';

class FeedbackService {
  FeedbackService._();

  static bool isHapticsEnabled = true;
  static bool isAudioEnabled = true;

  /// Haptic and retro chime feedback triggered when a habit is marked complete.
  /// Uses triple-beat success pattern (light → light → medium).
  static void habitCompleted() {
    if (isHapticsEnabled) {
      HapticChoreography.successPattern();
    }
    if (isAudioEnabled) {
      SystemSound.play(SystemSoundType.click);
      Future.delayed(const Duration(milliseconds: 70), () {
        SystemSound.play(SystemSoundType.click);
      });
    }
  }

  /// Gentle tap feedback for button clicks and interactions
  static void lightTap() {
    if (isHapticsEnabled) {
      HapticChoreography.selectionClick();
    }
    if (isAudioEnabled) {
      SystemSound.play(SystemSoundType.click);
    }
  }

  /// Celebratory vibration sequence when pet levels up or evolves
  static void levelUp() {
    if (isHapticsEnabled) {
      HapticChoreography.successPattern();
    }
    if (isAudioEnabled) {
      SystemSound.play(SystemSoundType.alert);
      Future.delayed(const Duration(milliseconds: 150), () {
        SystemSound.play(SystemSoundType.click);
      });
    }
  }

  /// Haptic pulse and interaction sound when tapping pet
  static void petTapped() {
    if (isHapticsEnabled) {
      HapticChoreography.lightImpact();
    }
    if (isAudioEnabled) {
      SystemSound.play(SystemSoundType.click);
    }
  }

  /// Haptic pulse when feeding pet
  static void feedPet() {
    if (isHapticsEnabled) {
      HapticChoreography.lightImpact();
    }
    if (isAudioEnabled) {
      SystemSound.play(SystemSoundType.click);
    }
  }

  /// Error feedback for validation failures, network errors
  static void error() {
    if (isHapticsEnabled) {
      HapticChoreography.errorPattern();
    }
  }
}
