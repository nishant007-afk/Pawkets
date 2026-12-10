import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/pet.dart';
import '../core/constants/game_constants.dart';
import '../services/adventure_service.dart';
import 'app_providers.dart';

String _todayKey() {
  return _dateKey(DateTime.now());
}

String _dateKey(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

class PetNotifier extends Notifier<Pet> {
  @override
  Pet build() {
    final storage = ref.watch(storageServiceProvider);
    final pet = storage.loadPet();
    return _applyHappinessDecay(pet);
  }

  Pet _applyHappinessDecay(Pet pet) {
    // Non-punitive behavioral design: pet remains warm and faithful.
    // Instead of starving or guilting the user, pet stays in a gentle resting state (>= 0.85).
    final today = _todayKey();
    final lastFedKey = 'hp_last_fed_${pet.id}';
    final prefs = ref.read(storageServiceProvider).prefs;
    final lastFed = prefs.getString(lastFedKey);

    if (lastFed == null || lastFed == today) {
      if (lastFed == null) prefs.setString(lastFedKey, today);
      return pet;
    }

    final lastFedDate = DateTime.tryParse(lastFed);
    if (lastFedDate == null) {
      prefs.setString(lastFedKey, today);
      return pet;
    }

    final daysSinceFed = DateTime.now().difference(lastFedDate).inDays;
    if (daysSinceFed <= 0) return pet;

    // Non-punitive: the companion never drops below a warm resting state.
    final newHappiness = pet.happiness < 0.85 ? 0.85 : pet.happiness;
    if (newHappiness != pet.happiness) {
      final updated = pet.copyWith(happiness: newHappiness);
      ref.read(storageServiceProvider).savePet(updated);
      return updated;
    }
    return pet;
  }

  void earnTreats(int amount) {
    if (amount <= 0) return;
    state = state.copyWith(availableFoodXp: state.availableFoodXp + amount);
    ref.read(storageServiceProvider).savePet(state);
  }

  void addAvailableFoodXp(int amount) => earnTreats(amount);

  /// Treats + adventure energy from one habit completion, applied as a
  /// single state write/save (previously two of each per tap).
  void grantHabitRewards(int xpAmount, {required int adventureEnergyAmount}) {
    if (xpAmount <= 0) return;
    final newEnergy = (state.adventureEnergy + adventureEnergyAmount).clamp(
      0,
      AdventureService.maxEnergy,
    );
    var updated = state.copyWith(
      availableFoodXp: state.availableFoodXp + xpAmount,
      adventureEnergy: newEnergy,
    );
    if (newEnergy >= (AdventureService.maxEnergy * 0.75).toInt() &&
        state.adventureStatus == AdventureStatus.idle) {
      updated = updated.copyWith(
        adventureStatus: AdventureStatus.exploring,
        adventureStartedAt: DateTime.now(),
      );
    }
    state = updated;
    ref.read(storageServiceProvider).savePet(state);
  }

  /// Undo counterpart of [grantHabitRewards]: claws back treats/XP and
  /// adventure energy in one state write/save.
  void revertHabitRewards(int xpAmount, {required int adventureEnergyAmount}) {
    if (xpAmount <= 0) return;
    Pet next;
    if (state.availableFoodXp >= xpAmount) {
      final remaining = state.availableFoodXp - xpAmount;
      next = state.copyWith(availableFoodXp: remaining < 0 ? 0 : remaining);
    } else {
      final fedDeduction = xpAmount - state.availableFoodXp;
      int newTotalFed = state.totalXpFed - fedDeduction;
      if (newTotalFed < 0) newTotalFed = 0;
      int newCurrentXp = state.currentXp - fedDeduction;
      int newLevel = state.level;
      while (newCurrentXp < 0 && newLevel > 1) {
        newLevel -= 1;
        newCurrentXp += GameConstants.xpForLevel(newLevel);
      }
      if (newCurrentXp < 0) {
        newCurrentXp = 0;
        newLevel = 1;
      }
      next = state.copyWith(
        currentXp: newCurrentXp,
        level: newLevel,
        availableFoodXp: 0,
        totalXpFed: newTotalFed,
        stage: PetStage.fromLevel(newLevel).stageNumber,
      );
    }
    final energy = next.adventureEnergy - adventureEnergyAmount;
    state = next.copyWith(adventureEnergy: energy < 0 ? 0 : energy);
    ref.read(storageServiceProvider).savePet(state);
  }

  void deductTreats(int amount) {
    if (amount <= 0) return;
    final next = state.availableFoodXp - amount;
    state = state.copyWith(availableFoodXp: next < 0 ? 0 : next);
    ref.read(storageServiceProvider).savePet(state);
  }

  /// Reverts XP granted when a habit completion is undone.
  /// 1. If un-fed food XP is available in the bowl, deducts from availableFoodXp.
  /// 2. If already fed to the companion, deducts directly from companion XP (and de-levels if needed),
  ///    keeping availableFoodXp at 0 to prevent infinite XP farming.
  void revertHabitCompletion(int xpAmount) {
    if (xpAmount <= 0) return;

    if (state.availableFoodXp >= xpAmount) {
      final next = state.availableFoodXp - xpAmount;
      state = state.copyWith(availableFoodXp: next < 0 ? 0 : next);
      ref.read(storageServiceProvider).savePet(state);
      return;
    }

    final fedDeduction = xpAmount - state.availableFoodXp;
    int newTotalFed = state.totalXpFed - fedDeduction;
    if (newTotalFed < 0) newTotalFed = 0;

    int newCurrentXp = state.currentXp - fedDeduction;
    int newLevel = state.level;

    while (newCurrentXp < 0 && newLevel > 1) {
      newLevel -= 1;
      newCurrentXp += GameConstants.xpForLevel(newLevel);
    }
    if (newCurrentXp < 0) {
      newCurrentXp = 0;
      newLevel = 1;
    }

    final newStage = PetStage.fromLevel(newLevel);

    state = state.copyWith(
      currentXp: newCurrentXp,
      level: newLevel,
      availableFoodXp: 0,
      totalXpFed: newTotalFed,
      stage: newStage.stageNumber,
    );
    ref.read(storageServiceProvider).savePet(state);
  }

  LevelUpEvent? feedPet(int amount, {bool commitImmediately = true}) {
    if (amount <= 0 || state.availableFoodXp <= 0) return null;
    final actualAmount = amount > state.availableFoodXp
        ? state.availableFoodXp
        : amount;

    int newAvailable = state.availableFoodXp - actualAmount;
    int newCurrentXp = state.currentXp + actualAmount;
    final oldLevel = state.level;
    int newLevel = state.level;
    final oldStage = PetStage.fromLevel(oldLevel);
    int newTotalFed = state.totalXpFed + actualAmount;
    final happinessGain = (0.15 * (1.0 - state.happiness)).clamp(0.0, 0.15);
    double newHappiness = (state.happiness + happinessGain).clamp(0.0, 1.0);

    final today = _todayKey();
    final lastFedKey = 'hp_last_fed_${state.id}';
    ref.read(storageServiceProvider).prefs.setString(lastFedKey, today);

    while (newCurrentXp >= GameConstants.xpForLevel(newLevel)) {
      newCurrentXp -= GameConstants.xpForLevel(newLevel);
      newLevel += 1;
    }

    final newStage = PetStage.fromLevel(newLevel);

    final resultingPet = state.copyWith(
      currentXp: newCurrentXp,
      level: newLevel,
      availableFoodXp: newAvailable,
      totalXpFed: newTotalFed,
      happiness: newHappiness,
      stage: newStage.stageNumber,
    );

    if (newLevel > oldLevel) {
      if (commitImmediately) {
        state = resultingPet;
        ref.read(storageServiceProvider).savePet(state);
      }
      return LevelUpEvent(
        oldLevel: oldLevel,
        newLevel: newLevel,
        oldStage: oldStage,
        newStage: newStage,
        resultingPet: resultingPet,
      );
    } else {
      state = resultingPet;
      ref.read(storageServiceProvider).savePet(state);
      return null;
    }
  }

  void commitPendingPet(Pet pet) {
    state = pet;
    ref.read(storageServiceProvider).savePet(state);
  }

  void setSpecies(PetSpecies species) {
    state = state.copyWith(species: species);
    ref.read(storageServiceProvider).savePet(state);
  }

  void addBonusFoodXp(int amount) {
    if (amount <= 0) return;
    state = state.copyWith(availableFoodXp: state.availableFoodXp + amount);
    ref.read(storageServiceProvider).savePet(state);
  }

  void addFoodXp(int amount) => addBonusFoodXp(amount);

  void rename(String name) {
    if (name.trim().isEmpty) return;
    state = state.copyWith(name: name.trim());
    ref.read(storageServiceProvider).savePet(state);
  }

  void addAdventureEnergy(int amount) {
    if (amount <= 0) return;
    final newEnergy = (state.adventureEnergy + amount).clamp(
      0,
      AdventureService.maxEnergy,
    );
    var updated = state.copyWith(adventureEnergy: newEnergy);

    if (newEnergy >= (AdventureService.maxEnergy * 0.75).toInt() &&
        state.adventureStatus == AdventureStatus.idle) {
      updated = updated.copyWith(
        adventureStatus: AdventureStatus.exploring,
        adventureStartedAt: DateTime.now(),
      );
    }

    state = updated;
    ref.read(storageServiceProvider).savePet(state);
  }

  void deductAdventureEnergy(int amount) {
    if (amount <= 0) return;
    final next = state.adventureEnergy - amount;
    state = state.copyWith(adventureEnergy: next < 0 ? 0 : next);
    ref.read(storageServiceProvider).savePet(state);
  }

  /// Cosmetic ids the painter can actually draw. Adventure finds with
  /// these ids are worn immediately on claim (see [claimDiscovery]).
  static const drawableAccessories = {
    'moss_hat',
    'starry_scarf',
    'flower_crown',
    'feather_badge',
  };

  /// Equips an owned accessory, or unequips with null. Unowned ids are
  /// ignored so the wardrobe can never conjure items not yet found.
  void equipAccessory(String? accessoryId) {
    if (accessoryId != null &&
        !state.ownedCosmetics.contains(accessoryId)) {
      return;
    }
    if (state.equippedAccessoryId == accessoryId) return;
    state = state.copyWith(
      equippedAccessoryId: accessoryId,
      clearEquippedAccessory: accessoryId == null,
    );
    ref.read(storageServiceProvider).savePet(state);
  }

  /// Sets (or clears, with null) the accessory tint.
  void setAccentColor(int? accentColorValue) {
    if (state.accentColorValue == accentColorValue) return;
    state = state.copyWith(
      accentColorValue: accentColorValue,
      clearAccentColor: accentColorValue == null,
    );
    ref.read(storageServiceProvider).savePet(state);
  }

  AdventureDiscovery? claimDiscovery() {
    if (state.adventureStatus != AdventureStatus.exploring) return null;
    if (state.adventureStartedAt == null) return null;

    final elapsed = DateTime.now().difference(state.adventureStartedAt!);
    if (elapsed.inHours < AdventureService.explorationDurationHours) {
      return null;
    }

    final discovery = AdventureService.getDiscovery();
    final isCosmetic = discovery.type == AdventureDiscoveryType.cosmetic;
    final updatedCosmetics = isCosmetic
        ? (state.ownedCosmetics.contains(discovery.id)
              ? state.ownedCosmetics
              : [...state.ownedCosmetics, discovery.id])
        : state.ownedCosmetics;

    state = state.copyWith(
      adventureStatus: AdventureStatus.ready,
      lastDiscovery: discovery,
      adventureEnergy: 0,
      ownedCosmetics: updatedCosmetics,
      // A drawable find is worn right away so the homecoming shows it;
      // the wardrobe can swap it later.
      equippedAccessoryId: isCosmetic &&
              drawableAccessories.contains(discovery.id)
          ? discovery.id
          : state.equippedAccessoryId,
    );
    ref.read(storageServiceProvider).savePet(state);
    return discovery;
  }

  void dismissDiscovery() {
    state = state.copyWith(
      adventureStatus: AdventureStatus.idle,
      clearDiscovery: true,
      clearAdventureStartedAt: true,
    );
    ref.read(storageServiceProvider).savePet(state);
  }

  void reload(Pet pet) {
    state = pet;
  }
}

final petProvider = NotifierProvider<PetNotifier, Pet>(PetNotifier.new);
