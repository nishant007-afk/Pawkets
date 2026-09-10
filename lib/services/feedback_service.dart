import 'package:flutter/services.dart';

class FeedbackService {
  FeedbackService._();

  static bool isHapticsEnabled = true;
  static bool isAudioEnabled = true;

  /// Haptic feedback triggered when a habit quest is marked complete
  static void questComplete() {
    if (isHapticsEnabled) {
      HapticFeedback.mediumImpact();
    }
    if (isAudioEnabled) {
      SystemSound.play(SystemSoundType.click);
    }
  }

  /// Gentle tap feedback for button clicks and interactions
  static void lightTap() {
    if (isHapticsEnabled) {
      HapticFeedback.selectionClick();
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
