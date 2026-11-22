import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../core/haptics/haptic_choreography.dart';

class FeedbackService {
  FeedbackService._();

  static const MethodChannel _soundChannel =
      MethodChannel('com.habitpet.habit_pet/sound');

  static bool isHapticsEnabled = true;
  static bool isAudioEnabled = true;
  static int _lastSoundMs = 0;
  static String _lastSoundType = '';

  static void _playSound(String type, {SystemSoundType fallback = SystemSoundType.click}) {
    if (!isAudioEnabled || kIsWeb || Platform.environment.containsKey('FLUTTER_TEST')) {
      return;
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastSoundMs < 220 && !(type == 'levelUp' && _lastSoundType != 'levelUp')) {
      return;
    }
    _lastSoundMs = now;
    _lastSoundType = type;
    if (Platform.isAndroid) {
      _soundChannel.invokeMethod('play', {'type': type}).catchError((_) {
        SystemSound.play(fallback);
      });
    } else {
      SystemSound.play(fallback);
    }
  }

  /// Cute ascending chime + triple-beat haptic when a habit is completed.
  static void habitCompleted() {
    if (isHapticsEnabled) {
      HapticChoreography.successPattern();
    }
    _playSound('complete');
  }

  /// Subtle tactile selection only (no noisy sound on routine UI taps).
  static void lightTap() {
    if (isHapticsEnabled) {
      HapticChoreography.selectionClick();
    }
  }

  /// Warm celebratory arpeggio when a companion levels up or evolves.
  static void levelUp() {
    if (isHapticsEnabled) {
      HapticChoreography.successPattern();
    }
    _playSound('levelUp', fallback: SystemSoundType.alert);
  }

  /// Playful chirp when petting your companion.
  static void petTapped() {
    if (isHapticsEnabled) {
      HapticChoreography.lightImpact();
    }
    _playSound('pet');
  }

  /// Cozy pluck when feeding your companion.
  static void feedPet() {
    if (isHapticsEnabled) {
      HapticChoreography.lightImpact();
    }
    _playSound('feed');
  }

  /// Soft low double-thud for validation errors.
  static void error() {
    if (isHapticsEnabled) {
      HapticChoreography.errorPattern();
    }
    _playSound('error');
  }
}
