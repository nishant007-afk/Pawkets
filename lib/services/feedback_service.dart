import 'package:flutter/services.dart';

class FeedbackService {
  FeedbackService._();

  static bool isHapticsEnabled = true;
  static bool isAudioEnabled = true;

  /// Haptic and retro chime feedback triggered when a habit quest is marked complete
  static void questComplete() {
    if (isHapticsEnabled) {
      HapticFeedback.mediumImpact();
    }
    if (isAudioEnabled) {
      SystemSound.play(SystemSoundType.click);
      // Double click sequence for 8-bit chime sensation
      Future.delayed(const Duration(milliseconds: 70), () {
        SystemSound.play(SystemSoundType.click);
      });
    }
  }

  /// Gentle tap feedback for button clicks and interactions
  static void lightTap() {
    if (isHapticsEnabled) {
      HapticFeedback.selectionClick();
    }
    if (isAudioEnabled) {
      SystemSound.play(SystemSoundType.click);
    }
  }

  /// Celebratory vibration sequence when pet levels up or evolves
  static void levelUp() {
    if (isHapticsEnabled) {
      HapticFeedback.heavyImpact();
      Future.delayed(const Duration(milliseconds: 120), () {
        HapticFeedback.mediumImpact();
      });
    }
    if (isAudioEnabled) {
      SystemSound.play(SystemSoundType.alert);
      Future.delayed(const Duration(milliseconds: 150), () {
        SystemSound.play(SystemSoundType.click);
      });
    }
  }

  /// Haptic pulse and interaction sound when interacting with pet
  static void petInteraction() {
    if (isHapticsEnabled) {
      HapticFeedback.selectionClick();
    }
    if (isAudioEnabled) {
      SystemSound.play(SystemSoundType.click);
    }
  }

  /// Haptic pulse when feeding pet
  static void feedPet() {
    if (isHapticsEnabled) {
      HapticFeedback.lightImpact();
    }
    if (isAudioEnabled) {
      SystemSound.play(SystemSoundType.click);
    }
  }
}
