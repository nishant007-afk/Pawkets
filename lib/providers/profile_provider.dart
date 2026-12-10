import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/habit.dart';
import '../models/user_profile.dart';
import 'app_providers.dart';

class ProfileNotifier extends Notifier<UserProfile> {
  @override
  UserProfile build() {
    final storage = ref.watch(storageServiceProvider);
    return storage.loadProfile();
  }

  void reload(UserProfile profile) {
    state = profile;
  }

  void addLifetimeXp(int xp) {
    final now = DateTime.now();
    final thisWeek = Habit.formatDate(Habit.weekStart(now));
    var weekXp = state.weekStartKey == thisWeek ? state.weekXp : 0;
    weekXp = (weekXp + xp).clamp(0, 99999999);

    final next = state.totalLifetimeXp + xp;
    state = state.copyWith(
      totalLifetimeXp: next < 0 ? 0 : next,
      weekXp: weekXp,
      weekStartKey: thisWeek,
    );
    ref.read(storageServiceProvider).saveProfile(state);
  }

  /// Lifetime/weekly XP and dewdrops from one habit toggle, applied as a
  /// single state write/save (previously two of each per tap).
  void applyHabitCompletion({
    required int xpDelta,
    required int dewdropsDelta,
  }) {
    final now = DateTime.now();
    final thisWeek = Habit.formatDate(Habit.weekStart(now));
    var weekXp = state.weekStartKey == thisWeek ? state.weekXp : 0;
    weekXp = (weekXp + xpDelta).clamp(0, 99999999);
    final nextTotal = state.totalLifetimeXp + xpDelta;
    state = state.copyWith(
      totalLifetimeXp: nextTotal < 0 ? 0 : nextTotal,
      weekXp: weekXp,
      weekStartKey: thisWeek,
      dewdrops: (state.dewdrops + dewdropsDelta).clamp(0, 999999),
    );
    ref.read(storageServiceProvider).saveProfile(state);
  }

  void activateDoubleXp(Duration duration) {
    state = state.copyWith(doubleXpUntil: DateTime.now().add(duration));
    ref.read(storageServiceProvider).saveProfile(state);
  }

  void addStreakShield(int count) {
    if (count <= 0) return;
    final next = state.streakShields + count;
    state = state.copyWith(streakShields: next > 5 ? 5 : next);
    ref.read(storageServiceProvider).saveProfile(state);
  }

  void updateUsername(String name) {
    if (name.trim().isEmpty) return;
    state = state.copyWith(username: name.trim(), displayName: name.trim());
    ref.read(storageServiceProvider).saveProfile(state);
  }

  void updateProfileDetails({
    String? username,
    String? displayName,
    String? handle,
    String? woodlandTitle,
    String? avatarPreset,
    String? avatarUrl,
    int? dailyRitualGoal,
  }) {
    state = state.copyWith(
      username: username?.trim().isNotEmpty == true ? username!.trim() : null,
      displayName: displayName?.trim().isNotEmpty == true
          ? displayName!.trim()
          : null,
      handle: handle?.trim().isNotEmpty == true ? handle!.trim() : null,
      woodlandTitle: woodlandTitle?.trim().isNotEmpty == true
          ? woodlandTitle!.trim()
          : null,
      avatarPreset: avatarPreset,
      avatarUrl: avatarUrl,
      dailyRitualGoal: dailyRitualGoal,
    );
    ref.read(storageServiceProvider).saveProfile(state);
  }

  void addDewdrops(int amount) {
    if (amount == 0) return;
    final next = (state.dewdrops + amount).clamp(0, 999999);
    state = state.copyWith(dewdrops: next);
    ref.read(storageServiceProvider).saveProfile(state);
  }

  bool purchaseWithDewdrops(
    String itemId,
    int cost, {
    bool isConsumable = false,
  }) {
    if (cost <= 0 || state.dewdrops < cost) return false;
    if (!isConsumable && state.unlockedShopIds.contains(itemId)) return false;
    if (itemId == 'perk_streak_shield' && state.streakShields >= 5) {
      return false;
    }

    final nextIds = isConsumable
        ? state.unlockedShopIds
        : [...state.unlockedShopIds, itemId];
    final nextShields = itemId == 'perk_streak_shield'
        ? (state.streakShields + 1).clamp(0, 5)
        : state.streakShields;

    state = state.copyWith(
      dewdrops: state.dewdrops - cost,
      unlockedShopIds: nextIds,
      streakShields: nextShields,
    );
    ref.read(storageServiceProvider).saveProfile(state);
    return true;
  }

  void unlockWithAd(String itemId) {
    if (itemId == 'reward_dewdrop_pouch') {
      addDewdrops(25);
      return;
    }
    if (state.unlockedShopIds.contains(itemId)) return;
    state = state.copyWith(unlockedShopIds: [...state.unlockedShopIds, itemId]);
    ref.read(storageServiceProvider).saveProfile(state);
  }

  bool useStreakShield() {
    if (state.streakShields <= 0) return false;
    state = state.copyWith(streakShields: state.streakShields - 1);
    ref.read(storageServiceProvider).saveProfile(state);
    return true;
  }
}

final profileProvider = NotifierProvider<ProfileNotifier, UserProfile>(
  ProfileNotifier.new,
);
