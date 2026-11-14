import 'package:flutter_test/flutter_test.dart';
import 'package:habit_pet/models/user_profile.dart';
import 'package:habit_pet/services/ad_service.dart';

void main() {
  group('AdService Tests', () {
    test('AdService provides valid AdMob test unit IDs', () {
      expect(AdService.androidRewardedUnitId, isNotEmpty);
    });

    test(
      'AdService rewarded ad triggers reward callback on test platforms',
      () {
        bool rewardGranted = false;
        int earnedAmount = 0;

        AdService.showRewardedAd(
          onRewardEarned: (amount, type) {
            rewardGranted = true;
            earnedAmount = amount;
          },
        );

        expect(rewardGranted, isTrue);
        expect(earnedAmount, 50);
      },
    );

    test('UserProfile Double XP getter reports correct active state', () {
      final now = DateTime.now();
      final activeProfile = UserProfile(
        id: 'u1',
        username: 'Hero',
        doubleXpUntil: now.add(const Duration(minutes: 10)),
      );
      expect(activeProfile.isDoubleXpActive, isTrue);

      final expiredProfile = UserProfile(
        id: 'u2',
        username: 'Hero',
        doubleXpUntil: now.subtract(const Duration(minutes: 1)),
      );
      expect(expiredProfile.isDoubleXpActive, isFalse);

      final nullProfile = UserProfile(
        id: 'u3',
        username: 'Hero',
        doubleXpUntil: null,
      );
      expect(nullProfile.isDoubleXpActive, isFalse);
    });
  });
}
