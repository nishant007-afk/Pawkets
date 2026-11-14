import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/game_theme.dart';
import '../../core/constants/game_constants.dart';
import '../../models/pet.dart';
import '../../providers/app_providers.dart';
import '../widgets/pet_canvas.dart';
import 'premium_screen.dart';
import '../../services/feedback_service.dart';
import '../widgets/app_page_route.dart';

class PetSanctuaryScreen extends ConsumerStatefulWidget {
  final bool isStarterSelection;

  const PetSanctuaryScreen({super.key, this.isStarterSelection = false});

  @override
  ConsumerState<PetSanctuaryScreen> createState() => _PetSanctuaryScreenState();
}

class _PetSanctuaryScreenState extends ConsumerState<PetSanctuaryScreen> {
  late PetSpecies _selectedSpecies;
  PetStage _previewStage = PetStage.juvenile;

  @override
  void initState() {
    super.initState();
    final currentPet = ref.read(petProvider);
    _selectedSpecies = currentPet.species;
    _previewStage = widget.isStarterSelection
        ? PetStage.juvenile
        : currentPet.petStage;
  }

  String _traitFor(PetSpecies sp) {
    switch (sp) {
      case PetSpecies.redPanda:
        return 'Calm and steady. Does well with simple routines.';
      case PetSpecies.forestFox:
        return 'Quick and curious. Likes a bit of variety.';
      case PetSpecies.snowLeopard:
        return 'Quiet and focused. Built for long streaks.';
      case PetSpecies.ironBear:
        return 'Grounded and tough. Keeps going day after day.';
    }
  }

  void _onConfirmSelection() {
    final isPro = ref.read(profileProvider).isPro;

    if (_selectedSpecies.isPremium && !isPro) {
      ScaffoldMessenger.of(context).removeCurrentSnackBar();
      Navigator.push(context, AppPageRoute(page: const PremiumScreen()));
      return;
    }

    ref.read(petProvider.notifier).setSpecies(_selectedSpecies);
    final storage = ref.read(storageServiceProvider);
    storage.saveHasSelectedStarterPet(true);
    FeedbackService.levelUp();

    final speciesName = _selectedSpecies.name;
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: const Duration(milliseconds: 2200),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        content: Row(
          children: [
            const Icon(
              Icons.auto_awesome,
              color: GameTheme.accentEmerald,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                widget.isStarterSelection
                    ? '$speciesName is with you.'
                    : 'Now with $speciesName.',
              ),
            ),
          ],
        ),
      ),
    );

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isPro = ref.watch(profileProvider).isPro;
    final currentPet = ref.watch(petProvider);

    final bg = isDark ? GameTheme.darkBackground : GameTheme.lightBackground;
    final surfaceColor = isDark
        ? GameTheme.darkSurface
        : GameTheme.lightSurface;
    final cardColor = isDark
        ? GameTheme.darkSurfaceCard
        : GameTheme.lightSurfaceCard;
    final borderColor = isDark
        ? GameTheme.darkSurfaceBorder
        : GameTheme.lightSurfaceBorder;
    final textPrimary = isDark
        ? GameTheme.darkTextPrimary
        : GameTheme.lightTextPrimary;
    final textSecondary = isDark
        ? GameTheme.darkTextSecondary
        : GameTheme.lightTextSecondary;

    final speciesColor = _selectedSpecies.baseColor;
    final isLocked = _selectedSpecies.isPremium && !isPro;
    final isCurrentlyActive = currentPet.species == _selectedSpecies;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        title: Text(
          widget.isStarterSelection ? 'Choose a companion' : 'Pet Garden',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: textPrimary,
          ),
        ),
        centerTitle: false,
        actions: [
          if (widget.isStarterSelection)
            TextButton(
              onPressed: () {
                ScaffoldMessenger.of(context).removeCurrentSnackBar();
                ref
                    .read(storageServiceProvider)
                    .saveHasSelectedStarterPet(true);
                Navigator.pop(context);
              },
              child: Text(
                'Skip',
                style: TextStyle(
                  color: textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Habitat preview
                    Container(
                      height: 280,
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: borderColor),
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 190,
                            height: 190,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: (isDark ? Colors.white : Colors.black)
                                  .withValues(alpha: isDark ? 0.04 : 0.03),
                              border: Border.all(color: borderColor),
                            ),
                          ),
                          Positioned(
                            bottom: 24,
                            child: Container(
                              width: 140,
                              height: 18,
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.28),
                                borderRadius: BorderRadius.circular(70),
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 220,
                            height: 220,
                            child: PetCanvas(
                              pet: Pet(
                                id: 'preview',
                                name: _selectedSpecies.name,
                                species: _selectedSpecies,
                                level: _previewStage.minLevel,
                                currentXp: 0,
                              ),
                              size: 220,
                            ),
                          ),
                          Positioned(
                            top: 12,
                            left: 12,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: surfaceColor.withValues(alpha: 0.9),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                _selectedSpecies.origin,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: textSecondary,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            top: 12,
                            right: 12,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: _selectedSpecies.isPremium
                                    ? GameTheme.accentGold.withValues(
                                        alpha: 0.18,
                                      )
                                    : GameTheme.accentEmerald.withValues(
                                        alpha: 0.18,
                                      ),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: _selectedSpecies.isPremium
                                      ? GameTheme.accentGold
                                      : GameTheme.accentEmerald,
                                ),
                              ),
                              child: Text(
                                _selectedSpecies.isPremium ? 'Pro' : 'Starter',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: _selectedSpecies.isPremium
                                      ? GameTheme.accentGold
                                      : GameTheme.accentEmerald,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Stage preview bar
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: surfaceColor,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: borderColor),
                      ),
                      child: Row(
                        children: PetStage.values.map((stage) {
                          final isSelected = _previewStage == stage;
                          return Expanded(
                            child: GestureDetector(
                              onTap: () =>
                                  setState(() => _previewStage = stage),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? GameTheme.primary
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  stage.title,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                    color: isSelected
                                        ? (isDark
                                              ? const Color(0xFF0E1511)
                                              : Colors.white)
                                        : textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Species info
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: borderColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _selectedSpecies.name,
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: textPrimary,
                                ),
                              ),
                              Text(
                                '${_previewStage.title} · Lv ${_previewStage.minLevel}+',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: speciesColor,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _previewStage.description,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.4,
                              color: textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Single companion selector row
                    Text(
                      'Companions',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: PetSpecies.values.map((sp) {
                        final isSelected = sp == _selectedSpecies;
                        final spLocked = sp.isPremium && !isPro;
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: GestureDetector(
                              onTap: () =>
                                  setState(() => _selectedSpecies = sp),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? sp.baseColor.withValues(
                                          alpha: isDark ? 0.20 : 0.10,
                                        )
                                      : cardColor,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isSelected
                                        ? sp.baseColor
                                        : borderColor,
                                    width: isSelected ? 1.5 : 1,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Stack(
                                      clipBehavior: Clip.none,
                                      children: [
                                        Container(
                                          width: 46,
                                          height: 46,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: sp.baseColor.withValues(
                                              alpha: 0.18,
                                            ),
                                          ),
                                          child: Center(
                                            child: PetFaceAvatar(
                                              species: sp,
                                              size: 40,
                                            ),
                                          ),
                                        ),
                                        if (spLocked)
                                          Positioned(
                                            top: -2,
                                            right: -2,
                                            child: Container(
                                              padding: const EdgeInsets.all(2),
                                              decoration: const BoxDecoration(
                                                color: GameTheme.accentGold,
                                                shape: BoxShape.circle,
                                              ),
                                              child: const Icon(
                                                Icons.lock_rounded,
                                                size: 9,
                                                color: Colors.black,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      sp.name.split(' ').first,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: isSelected
                                            ? FontWeight.w700
                                            : FontWeight.w600,
                                        color: isSelected
                                            ? textPrimary
                                            : textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),

                    // Growth
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: borderColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Growth',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: textPrimary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          _roadmapRow(
                            'Egg',
                            'Lv 1 · 0–99 XP',
                            PetStage.egg,
                            _previewStage,
                            textPrimary,
                            textSecondary,
                            speciesColor,
                          ),
                          _roadmapRow(
                            'Hatchling',
                            'Lv 2–3 · 100–249 XP',
                            PetStage.hatchling,
                            _previewStage,
                            textPrimary,
                            textSecondary,
                            speciesColor,
                          ),
                          _roadmapRow(
                            'Juvenile',
                            'Lv 4–5 · 250–599 XP',
                            PetStage.juvenile,
                            _previewStage,
                            textPrimary,
                            textSecondary,
                            speciesColor,
                          ),
                          _roadmapRow(
                            'Awakened Guardian',
                            'Lv 6+ · 600+ XP',
                            PetStage.awakened,
                            _previewStage,
                            textPrimary,
                            textSecondary,
                            speciesColor,
                          ),
                          const SizedBox(height: 10),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: surfaceColor,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: borderColor),
                            ),
                            child: Text(
                              _traitFor(_selectedSpecies),
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.4,
                                color: textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isLocked
                        ? GameTheme.accentGold
                        : (isCurrentlyActive ? borderColor : GameTheme.primary),
                    foregroundColor: isLocked
                        ? Colors.black
                        : (isCurrentlyActive
                              ? textSecondary
                              : (isDark
                                    ? const Color(0xFF0E1511)
                                    : Colors.white)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  onPressed: isCurrentlyActive ? null : _onConfirmSelection,
                  child: Text(
                    isLocked
                        ? 'Unlock ${_selectedSpecies.name} with Pro'
                        : (isCurrentlyActive
                              ? 'Active companion'
                              : (widget.isStarterSelection
                                    ? 'Adopt ${_selectedSpecies.name}'
                                    : 'Select ${_selectedSpecies.name}')),
                    style: const TextStyle(
                      fontSize: 14,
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

  Widget _roadmapRow(
    String title,
    String xp,
    PetStage stage,
    PetStage current,
    Color textPrimary,
    Color textSecondary,
    Color accent,
  ) {
    final active = stage == current;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(
            active ? Icons.radio_button_checked : Icons.radio_button_off,
            size: 18,
            color: active ? accent : textSecondary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                color: active ? textPrimary : textSecondary,
              ),
            ),
          ),
          Text(
            xp,
            style: TextStyle(
              fontSize: 12,
              color: active ? accent : textSecondary,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
