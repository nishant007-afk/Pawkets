import 'dart:math' as math;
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
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          color: textPrimary,
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.isStarterSelection
              ? 'Choose Companion'
              : 'Companion Sanctuary',
          style: TextStyle(
            fontFamily: GameTextStyles.displayFamily,
            fontSize: 19,
            fontWeight: FontWeight.w700,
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
                            borderRadius:
                                BorderRadius.circular(GameRadius.pill),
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
                              fontWeight:
                                  isSel ? FontWeight.w700 : FontWeight.w600,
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
                            size: 205,
                            showAmbientGlow: false,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            displayName,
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
                            style: TextStyle(
                              fontFamily: GameTextStyles.bodyFamily,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: textSecondary,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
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

            const SizedBox(height: 12),

            // ── Companion Notes (Milestone Lore & Dynamic Stats) ──────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                children: [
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
                          Text(
                            isLocked
                                ? 'Previewing ${displayStage.title} Stage · Unlocks at Lv. ${displayStage.minLevel}'
                                : 'Previewing ${displayStage.title} Stage (Unlocked)',
                            style: TextStyle(
                              fontFamily: GameTextStyles.bodyFamily,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isLocked
                                  ? GameTheme.amberText(isDark)
                                  : GameTheme.forestOf(isDark),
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
                height: 52,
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
                            : (isUnlocked ? FontWeight.w600 : FontWeight.w500),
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
    final w = size.width;
    final h = size.height;

    final skyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? [
                GameTheme.darkSurface,
                GameTheme.primaryLight.withValues(alpha: 0.10),
              ]
            : [
                GameTheme.surface,
                GameTheme.primary.withValues(alpha: 0.08),
              ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), skyPaint);

    // Soft calm radial halo behind the companion (~14% opacity)
    final haloPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          (isDark ? GameTheme.primaryLight : GameTheme.primary)
              .withValues(alpha: isDark ? 0.14 : 0.12),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(center: Offset(w * 0.5, h * 0.42), radius: w * 0.42),
      );
    canvas.drawCircle(Offset(w * 0.5, h * 0.42), w * 0.42, haloPaint);

    // Distant misty ridge (~12% opacity)
    final ridgePaint = Paint()
      ..color = (isDark ? GameTheme.primaryLight : GameTheme.primary)
          .withValues(alpha: isDark ? 0.10 : 0.11);
    final ridgePath = Path()
      ..moveTo(0, h * 0.68)
      ..quadraticBezierTo(w * 0.28, h * 0.60, w * 0.55, h * 0.66)
      ..quadraticBezierTo(w * 0.80, h * 0.70, w, h * 0.63)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(ridgePath, ridgePaint);

    // Grounded calm sage hill pedestal (~18% opacity)
    final hillPaint = Paint()
      ..color = (isDark ? GameTheme.primaryLight : GameTheme.primary)
          .withValues(alpha: isDark ? 0.16 : 0.17);
    final hillPath = Path()
      ..moveTo(0, h * 0.74)
      ..quadraticBezierTo(w * 0.5, h * 0.66, w, h * 0.74)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(hillPath, hillPaint);

    // Subtle botanical stone ring under companion feet
    final padPaint = Paint()
      ..color = (isDark ? GameTheme.primaryLight : GameTheme.primary)
          .withValues(alpha: isDark ? 0.20 : 0.18);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.67),
        width: w * 0.44,
        height: 22,
      ),
      padPaint,
    );

    // Subtle pine silhouettes on left & right edges (~18% opacity)
    final treePaint = Paint()
      ..color = (isDark ? GameTheme.primaryLight : GameTheme.primary)
          .withValues(alpha: isDark ? 0.18 : 0.18);
    for (final tx in [w * 0.12, w * 0.88]) {
      final ty = h * 0.70;
      final tree = Path()
        ..moveTo(tx, ty - 28)
        ..lineTo(tx + 10, ty)
        ..lineTo(tx - 10, ty)
        ..close();
      canvas.drawPath(tree, treePaint);
    }

    // Subtle border around the stage card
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
