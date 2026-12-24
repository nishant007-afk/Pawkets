import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/game_constants.dart';
import '../../core/theme/game_theme.dart';
import '../widgets/sanctuary_scenery_painter.dart';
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

    final bg = GameTheme.canvasOf(isDark);
    final textPrimary = GameTheme.textPrimaryOf(isDark);
    final textSecondary = GameTheme.textSecondaryOf(isDark);
    final primaryCol = GameTheme.primaryOf(isDark);
    final onPrimaryCol = GameTheme.onPrimaryOf(isDark);

    final activeSpecies = _speciesList[_selectedSpeciesIndex];
    final isCurrentlyActive = currentPet.species == activeSpecies;
    final actualStage = currentPet.petStage;
    final displayStage = _previewStage ?? actualStage;
    final isPreviewing = _previewStage != null && _previewStage != actualStage;
    final isLocked = displayStage.minLevel > currentPet.level;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 20,
            color: textPrimary,
          ),
          tooltip: 'Back',
          onPressed: () {
            FeedbackService.lightTap();
            Navigator.pop(context);
          },
        ),
        title: Text(
          widget.isStarterSelection
              ? 'Choose Companion'
              : 'Companion Sanctuary',
          style: TextStyle(
            fontFamily: GameTextStyles.displayFamily,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            color: textPrimary,
          ),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // ── Sleek 4-Pill Species Selector ──────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const ClampingScrollPhysics(),
                child: Row(
                  children: List.generate(_speciesList.length, (idx) {
                    final sp = _speciesList[idx];
                    final isSel = idx == _selectedSpeciesIndex;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GestureDetector(
                        onTap: () {
                          FeedbackService.lightTap();
                          setState(() {
                            _selectedSpeciesIndex = idx;
                            _previewStage = null;
                          });
                          _speciesPageController.animateToPage(
                            idx,
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOutCubic,
                          );
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: isSel
                                ? primaryCol
                                : GameTheme.surfaceOf(isDark),
                            borderRadius: BorderRadius.circular(
                              GameRadius.pill,
                            ),
                            border: Border.all(
                              color: isSel
                                  ? primaryCol
                                  : GameTheme.borderOf(isDark),
                              width: 1.4,
                            ),
                            boxShadow: isSel
                                ? [
                                    BoxShadow(
                                      color: primaryCol.withValues(alpha: 0.25),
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
                              fontWeight: isSel
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color: isSel ? onPrimaryCol : textPrimary,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),

            // ── Upper Half: Scenic Sanctuary Stage & Pet Graphic ───────────
            Expanded(
              flex: 5,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 6,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(GameRadius.xxl),
                        child: CustomPaint(
                          painter: _SanctuaryPedestalBackdropPainter(
                            isDark: isDark,
                            accentColor: activeSpecies.baseColor,
                          ),
                        ),
                      ),
                    ),
                  ),
                  PageView.builder(
                    controller: _speciesPageController,
                    itemCount: _speciesList.length,
                    onPageChanged: (idx) {
                      FeedbackService.lightTap();
                      setState(() => _selectedSpeciesIndex = idx);
                    },
                    itemBuilder: (context, idx) {
                      final species = _speciesList[idx];
                      final isOwnSpecies = species == currentPet.species;
                      final displayName = isOwnSpecies
                          ? '${currentPet.name} · ${species.name}'
                          : species.name;
                      // Size the pet to the slot actually available: a
                      // fixed 205dp canvas overflowed this flexible stage
                      // on short/landscape screens.
                      return LayoutBuilder(
                        builder: (context, constraints) {
                          // Shrink the canvas at large text scales so the
                          // name/temperament lines below it still fit the
                          // fixed-height stage slot.
                          final textScaleFactor =
                              MediaQuery.textScalerOf(context).scale(16) / 16;
                          final reserved =
                              64.0 + (textScaleFactor - 1.0) * 16.0;
                          final petSize =
                              ((constraints.maxHeight - reserved) /
                                      textScaleFactor)
                                  .clamp(48.0, 205.0);
                          return FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 280),
                                  switchInCurve: Curves.easeOutBack,
                                  switchOutCurve: Curves.easeInCubic,
                                  transitionBuilder: (child, animation) =>
                                      FadeTransition(
                                        opacity: animation,
                                        child: ScaleTransition(
                                          scale: Tween<double>(
                                            begin: 0.88,
                                            end: 1.0,
                                          ).animate(animation),
                                          child: child,
                                        ),
                                      ),
                                  child: KeyedSubtree(
                                    key: ValueKey(
                                      '${species.name}_${displayStage.stageNumber}',
                                    ),
                                    child: PetCanvas(
                                      pet: Pet(
                                        id: 'garden_${species.name}',
                                        name: displayName,
                                        species: species,
                                        level: displayStage.minLevel,
                                        stage: displayStage.stageNumber,
                                        equippedAccessoryId: null,
                                        accentColorValue: null,
                                      ),
                                      size: petSize,
                                      showAmbientGlow: false,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  displayName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: GameTextStyles.displayFamily,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                    color: textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${species.temperament} · ${species.origin}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: GameTextStyles.bodyFamily,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
                ],
              ),
            ),

            // ── Lower Section: Scrollable Timeline, Lore Notes & Bottom Action ──
            Expanded(
              flex: 4,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 6,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Stage Timeline: Egg — Hatchling — Young — Adult
                    _buildStageTimeline(
                      displayStage: displayStage,
                      currentLevel: currentPet.level,
                      isDark: isDark,
                    ),

                    const SizedBox(height: 12),

                    // Companion Notes (Milestone Lore & Dynamic Stats)
                    Text(
                      isPreviewing
                          ? '${activeSpecies.name} · ${displayStage.title} Stage'
                          : isCurrentlyActive
                          ? '${currentPet.name} · ${actualStage.title} Stage (Lv. ${currentPet.level})'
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
                              ? GameTheme.amberFill(isDark)
                              : GameTheme.completedRowFill(isDark),
                          borderRadius: BorderRadius.circular(GameRadius.pill),
                          border: Border.all(
                            color: isLocked
                                ? GameTheme.amberBorder(isDark)
                                : GameTheme.completedRowBorder(isDark),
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
                                  ? GameTheme.amberText(isDark)
                                  : GameTheme.forestOf(isDark),
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                isLocked
                                    ? 'Previewing ${displayStage.title} Stage · Unlocks at Lv. ${displayStage.minLevel}'
                                    : 'Previewing ${displayStage.title} Stage (Unlocked)',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: GameTextStyles.bodyFamily,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: isLocked
                                      ? GameTheme.amberText(isDark)
                                      : GameTheme.forestOf(isDark),
                                ),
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

                    const SizedBox(height: 18),
                  ],
                ),
              ),
            ),

            // ── Bottom Action Pinned Above Bottom Insets ───────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: Container(
                width: double.infinity,
                constraints: const BoxConstraints(minHeight: 52),
                child: ElevatedButton(
                  onPressed: isCurrentlyActive
                      ? null
                      : () => _onConfirmSelection(activeSpecies),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryCol,
                    foregroundColor: onPrimaryCol,
                    disabledBackgroundColor: GameTheme.disabledFillOf(isDark),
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
                      fontSize: 15.5,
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

    final unreachedColor = GameTheme.borderOf(isDark);
    final primaryCol = GameTheme.primaryOf(isDark);
    // At large accessibility text scales the four stage labels alone
    // exceed the timeline width; hide them there (the preview pill
    // below still names the selected stage).
    final showLabels = MediaQuery.textScalerOf(context).scale(16) / 16 < 1.4;

    return Row(
      children: List.generate(stages.length * 2 - 1, (index) {
        if (index.isOdd) {
          final lineStageIdx = index ~/ 2;
          final nextStage = stages[lineStageIdx + 1].$2;
          final isReached = nextStage.minLevel <= currentLevel;
          return Expanded(
            child: Container(
              height: 2.0,
              color: isReached ? primaryCol : unreachedColor,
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
                    color: isUnlocked ? primaryCol : unreachedColor,
                    border: isSelected
                        ? Border.all(
                            color: isDark
                                ? Colors.white
                                : GameTheme.primaryDark,
                            width: 2.0,
                          )
                        : null,
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: primaryCol.withValues(alpha: 0.4),
                              blurRadius: 6,
                              spreadRadius: 1,
                            ),
                          ]
                        : null,
                  ),
                ),
                const SizedBox(height: 6),
                if (showLabels)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (!isUnlocked) ...[
                        Icon(
                          Icons.lock_rounded,
                          size: 9,
                          color: GameTheme.textMutedOf(isDark),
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
                              : (isUnlocked
                                    ? FontWeight.w600
                                    : FontWeight.w500),
                          color: isSelected
                              ? primaryCol
                              : (isUnlocked
                                    ? GameTheme.textPrimaryOf(isDark)
                                    : GameTheme.textMutedOf(isDark)),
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

/// Paints a cozy sanctuary backdrop and grounded hill pedestal inside PetGardenScreen
class _SanctuaryPedestalBackdropPainter extends CustomPainter {
  final bool isDark;
  final Color accentColor;

  const _SanctuaryPedestalBackdropPainter({
    required this.isDark,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    SanctuarySceneryPainter.paintAtmosphere(
      canvas,
      size,
      isDark: isDark,
      phase: 0.25,
      horizonBias: 0.62,
    );
    final w = size.width;
    final h = size.height;
    final borderPaint = Paint()
      ..color = isDark ? GameTheme.darkSurfaceBorder : GameTheme.surfaceBorder
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0.5, 0.5, w - 1, h - 1),
        const Radius.circular(GameRadius.xxl),
      ),
      borderPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _SanctuaryPedestalBackdropPainter oldDelegate) =>
      oldDelegate.isDark != isDark || oldDelegate.accentColor != accentColor;
}
