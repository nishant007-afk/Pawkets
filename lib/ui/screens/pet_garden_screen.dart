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
  late PageController _speciesPageController;
  late int _selectedSpeciesIndex;

  @override
  void initState() {
    super.initState();
    final currentPet = ref.read(petProvider);
    _selectedSpeciesIndex = PetSpecies.values.indexOf(currentPet.species);
    if (_selectedSpeciesIndex < 0) _selectedSpeciesIndex = 0;
    _speciesPageController = PageController(
      initialPage: _selectedSpeciesIndex,
    );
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

    final activeSpecies = PetSpecies.values[_selectedSpeciesIndex];
    final isCurrentlyActive = currentPet.species == activeSpecies;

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
            // ── Upper Half: Seamless Pet Graphic ───────────────────────────
            Expanded(
              flex: 5,
              child: PageView.builder(
                controller: _speciesPageController,
                itemCount: PetSpecies.values.length,
                onPageChanged: (idx) {
                  FeedbackService.lightTap();
                  setState(() => _selectedSpeciesIndex = idx);
                },
                itemBuilder: (context, idx) {
                  final species = PetSpecies.values[idx];
                  return Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      PetCanvas(
                        pet: Pet(
                          id: 'garden_${species.name}',
                          name: isCurrentlyActive ? currentPet.name : species.name,
                          species: species,
                          level: currentPet.level,
                          currentXp: currentPet.currentXp,
                        ),
                        size: 210,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        isCurrentlyActive ? currentPet.name : species.name,
                        style: TextStyle(
                          fontFamily: GameTextStyles.displayFamily,
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        species.temperament,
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
              child: _buildStageTimeline(currentPet.petStage, isDark),
            ),

            const SizedBox(height: 16),

            // ── Companion Notes (Milestone Lore & Stats) ───────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                children: [
                  Text(
                    '${currentPet.name} is in the ${currentPet.stageTitle} stage.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: GameTextStyles.bodyFamily,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Consistent habits bring nourishment. Together for 14 active days with steady progression.',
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

  Widget _buildStageTimeline(PetStage currentStage, bool isDark) {
    const stages = [
      ('Egg', PetStage.egg),
      ('Hatchling', PetStage.hatchling),
      ('Young', PetStage.baby),
      ('Adult', PetStage.adult),
    ];

    final currentIndex = stages.indexWhere((s) => s.$2 == currentStage);
    final activeIdx = currentIndex >= 0 ? currentIndex : 1;
    final unreachedColor = isDark ? GameTheme.darkSurfaceBorder : GameTheme.surfaceBorder;

    return Row(
      children: List.generate(stages.length * 2 - 1, (index) {
        if (index.isOdd) {
          final lineStageIdx = index ~/ 2;
          final isReached = lineStageIdx < activeIdx;
          return Expanded(
            child: Container(
              height: 2.0,
              color: isReached ? GameTheme.primary : unreachedColor,
            ),
          );
        }

        final stageIdx = index ~/ 2;
        final (label, _) = stages[stageIdx];
        final isReached = stageIdx <= activeIdx;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isReached ? GameTheme.primary : unreachedColor,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontFamily: GameTextStyles.bodyFamily,
                fontSize: 11,
                fontWeight: isReached ? FontWeight.w700 : FontWeight.w500,
                color: isReached
                    ? (isDark ? GameTheme.primaryLight : GameTheme.primary)
                    : (isDark ? GameTheme.darkTextMuted : GameTheme.lightTextMuted),
              ),
            ),
          ],
        );
      }),
    );
  }
}
