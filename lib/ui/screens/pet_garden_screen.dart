import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/game_constants.dart';
import '../../core/theme/game_theme.dart';
import '../../models/pet.dart';
import '../../providers/app_providers.dart';
import '../widgets/pet_canvas.dart';
import '../../services/feedback_service.dart';

class PetGardenScreen extends ConsumerStatefulWidget {
  final bool isStarterSelection;

  const PetGardenScreen({super.key, this.isStarterSelection = false});

  @override
  ConsumerState<PetGardenScreen> createState() => _PetGardenScreenState();
}

class _PetGardenScreenState extends ConsumerState<PetGardenScreen> {
  late final PageController _speciesPageController;
  int _selectedSpeciesIndex = 0;
  PetStage? _previewStage;

  static const _speciesList = [
    PetSpecies.redPanda,
    PetSpecies.forestFox,
    PetSpecies.snowLeopard,
    PetSpecies.ironBear,
  ];

  @override
  void initState() {
    super.initState();
    final currentPet = ref.read(petProvider);
    final initialIndex = _speciesList.indexOf(currentPet.species);
    _selectedSpeciesIndex = initialIndex >= 0 ? initialIndex : 0;
    _speciesPageController = PageController(
      initialPage: _selectedSpeciesIndex,
      viewportFraction: 1.0,
    );
    _previewStage = currentPet.petStage;
  }

  @override
  void dispose() {
    _speciesPageController.dispose();
    super.dispose();
  }

  void _onConfirmSelection(PetSpecies species) {
    ref.read(petProvider.notifier).setSpecies(species);
    final storage = ref.read(storageServiceProvider);
    storage.saveHasSelectedStarterPet(true);
    ref.invalidate(liveLeaderboardProvider);
    FeedbackService.levelUp();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final currentPet = ref.watch(petProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bg = isDark ? GameTheme.darkBackground : GameTheme.canvas;
    final textPrimary = isDark
        ? GameTheme.darkTextPrimary
        : GameTheme.lightTextPrimary;
    final textSecondary = isDark
        ? GameTheme.darkTextSecondary
        : GameTheme.lightTextSecondary;

    final activeSpecies = _speciesList[_selectedSpeciesIndex];
    final isCurrentlyActive = currentPet.species == activeSpecies;
    final actualStage = currentPet.petStage;
    final displayStage = _previewStage ?? actualStage;
    final isPreviewing = _previewStage != null && _previewStage != actualStage;
    final isLocked = displayStage.minLevel > currentPet.level;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          color: textPrimary,
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.isStarterSelection ? 'Choose Companion' : 'Companion Progression',
          style: TextStyle(
            fontFamily: GameTextStyles.displayFamily,
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: textPrimary,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // ── Sleek 4-Pill Species Selector ──────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: List.generate(_speciesList.length, (idx) {
                    final sp = _speciesList[idx];
                    final isSel = idx == _selectedSpeciesIndex;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GestureDetector(
                        onTap: () {
                          FeedbackService.lightTap();
                          setState(() => _selectedSpeciesIndex = idx);
                          _speciesPageController.animateToPage(
                            idx,
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOutCubic,
                          );
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: isSel
                                ? (isDark ? GameTheme.primaryLight : GameTheme.primary)
                                : (isDark ? GameTheme.darkSurfaceCard : Colors.white),
                            borderRadius: BorderRadius.circular(GameRadius.pill),
                            border: Border.all(
                              color: isSel
                                  ? (isDark ? GameTheme.primaryLight : GameTheme.primary)
                                  : (isDark ? GameTheme.darkSurfaceBorder : GameTheme.surfaceBorder),
                              width: 1.5,
                            ),
                            boxShadow: isSel
                                ? [
                                    BoxShadow(
                                      color: GameTheme.primary.withValues(alpha: 0.25),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Text(
                            sp.name,
                            style: TextStyle(
                              fontFamily: GameTextStyles.bodyFamily,
                              fontSize: 13,
                              fontWeight: isSel ? FontWeight.w700 : FontWeight.w600,
                              color: isSel
                                  ? (isDark ? const Color(0xFF0E1712) : Colors.white)
                                  : (isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),

            // ── Upper Half: Seamless Pet Graphic ───────────────────────────
            Expanded(
              flex: 5,
              child: PageView.builder(
                controller: _speciesPageController,
                itemCount: _speciesList.length,
                onPageChanged: (idx) {
                  FeedbackService.lightTap();
                  setState(() => _selectedSpeciesIndex = idx);
                },
                itemBuilder: (context, idx) {
                  final species = _speciesList[idx];
                  final displayName = isCurrentlyActive
                      ? '${currentPet.name} · ${species.name}'
                      : species.name;
                  return Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      PetCanvas(
                        pet: Pet(
                          id: 'garden_${species.name}',
                          name: displayName,
                          species: species,
                          level: displayStage.minLevel,
                          stage: displayStage.stageNumber,
                        ),
                        size: 210,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        displayName,
                        style: TextStyle(
                          fontFamily: GameTextStyles.displayFamily,
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${species.temperament} · ${species.origin}',
                        style: TextStyle(
                          fontFamily: GameTextStyles.bodyFamily,
                          fontSize: 13,
                          color: textSecondary,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),

            // ── Stage Timeline: Egg — Hatchling — Young — Adult ───────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 8),
              child: _buildStageTimeline(
                displayStage: displayStage,
                currentLevel: currentPet.level,
                isDark: isDark,
              ),
            ),

            const SizedBox(height: 14),

            // ── Companion Notes (Milestone Lore & Dynamic Stats) ──────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                children: [
                  Text(
                    isCurrentlyActive
                        ? '${currentPet.name} is in the ${actualStage.title} stage (Lv. ${currentPet.level})'
                        : '${activeSpecies.name} · ${displayStage.title} Stage',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: GameTextStyles.displayFamily,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                  if (isPreviewing) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: isLocked
                            ? (isDark
                                ? const Color(0xFF2E2215)
                                : const Color(0xFFFEF3C7))
                            : (isDark
                                ? const Color(0xFF142C1E)
                                : const Color(0xFFD1FAE5)),
                        borderRadius: BorderRadius.circular(GameRadius.pill),
                        border: Border.all(
                          color: isLocked
                              ? const Color(0xFFF59E0B)
                              : const Color(0xFF10B981),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isLocked
                                ? Icons.lock_outline_rounded
                                : Icons.visibility_outlined,
                            size: 13,
                            color: isLocked
                                ? const Color(0xFFD97706)
                                : const Color(0xFF059669),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            isLocked
                                ? 'Previewing ${displayStage.title} Stage · Unlocks at Lv. ${displayStage.minLevel}'
                                : 'Previewing ${displayStage.title} Stage (Unlocked)',
                            style: TextStyle(
                              fontFamily: GameTextStyles.bodyFamily,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isLocked
                                  ? const Color(0xFFB45309)
                                  : const Color(0xFF047857),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    displayStage.description,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: GameTextStyles.bodyFamily,
                      fontSize: 13,
                      height: 1.45,
                      color: textSecondary,
                    ),
                  ),
                ],
              ),
            ),

            const Spacer(flex: 2),

            // ── Bottom Action ──────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: isCurrentlyActive
                      ? null
                      : () => _onConfirmSelection(activeSpecies),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: GameTheme.primary,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: isDark
                        ? GameTheme.darkSurfaceBorderSubtle
                        : GameTheme.surfaceBorderSubtle,
                    disabledForegroundColor: textSecondary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(GameRadius.pill),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    isCurrentlyActive
                        ? 'Current Companion'
                        : (widget.isStarterSelection
                            ? 'Select ${activeSpecies.name}'
                            : 'Switch to ${activeSpecies.name}'),
                    style: const TextStyle(
                      fontFamily: GameTextStyles.bodyFamily,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStageTimeline({
    required PetStage displayStage,
    required int currentLevel,
    required bool isDark,
  }) {
    const stages = [
      ('Egg', PetStage.egg),
      ('Hatchling', PetStage.hatchling),
      ('Young', PetStage.baby),
      ('Adult', PetStage.adult),
    ];

    final unreachedColor =
        isDark ? GameTheme.darkSurfaceBorder : GameTheme.surfaceBorder;

    return Row(
      children: List.generate(stages.length * 2 - 1, (index) {
        if (index.isOdd) {
          final lineStageIdx = index ~/ 2;
          final nextStage = stages[lineStageIdx + 1].$2;
          final isReached = nextStage.minLevel <= currentLevel;
          return Expanded(
            child: Container(
              height: 2.0,
              color: isReached ? GameTheme.primary : unreachedColor,
            ),
          );
        }

        final stageIdx = index ~/ 2;
        final (label, petStage) = stages[stageIdx];
        final isSelected = petStage == displayStage;
        final isUnlocked = petStage.minLevel <= currentLevel;

        return GestureDetector(
          onTap: () {
            FeedbackService.lightTap();
            setState(() => _previewStage = petStage);
          },
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: isSelected ? 18 : 12,
                  height: isSelected ? 18 : 12,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isUnlocked ? GameTheme.primary : unreachedColor,
                    border: isSelected
                        ? Border.all(
                            color: isDark ? Colors.white : GameTheme.primaryDark,
                            width: 2.0,
                          )
                        : null,
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: GameTheme.primary.withValues(alpha: 0.4),
                              blurRadius: 6,
                              spreadRadius: 1,
                            ),
                          ]
                        : null,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!isUnlocked) ...[
                      Icon(
                        Icons.lock_rounded,
                        size: 9,
                        color: isDark
                            ? GameTheme.darkTextMuted
                            : GameTheme.lightTextMuted,
                      ),
                      const SizedBox(width: 2),
                    ],
                    Text(
                      label,
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 11,
                        fontWeight: isSelected
                            ? FontWeight.w800
                            : (isUnlocked ? FontWeight.w600 : FontWeight.w500),
                        color: isSelected
                            ? (isDark ? GameTheme.primaryLight : GameTheme.primary)
                            : (isUnlocked
                                ? (isDark
                                    ? GameTheme.darkTextPrimary
                                    : GameTheme.lightTextPrimary)
                                : (isDark
                                    ? GameTheme.darkTextMuted
                                    : GameTheme.lightTextMuted)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}
