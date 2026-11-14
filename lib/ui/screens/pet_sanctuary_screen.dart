import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/game_constants.dart';
import '../../core/theme/game_theme.dart';
import '../../models/pet.dart';
import '../../providers/app_providers.dart';
import '../widgets/pet_canvas.dart';
import 'premium_screen.dart';
import '../../services/feedback_service.dart';
import '../widgets/app_page_route.dart';

class PetSanctuaryScreen extends ConsumerStatefulWidget {
  final bool isStarterSelection;

  const PetSanctuaryScreen({
    super.key,
    this.isStarterSelection = false,
  });

  @override
  ConsumerState<PetSanctuaryScreen> createState() => _PetSanctuaryScreenState();
}

class _PetSanctuaryScreenState extends ConsumerState<PetSanctuaryScreen> {
  late PetSpecies _selectedSpecies;
  PetStage _previewStage = PetStage.awakened;
  int _filterIndex = 0; // 0: All, 1: Free, 2: Mythic Pro

  @override
  void initState() {
    super.initState();
    final currentPet = ref.read(petProvider);
    _selectedSpecies = currentPet.species;
    // For starter selection, show adult preview first so the player sees the full form
    _previewStage = widget.isStarterSelection ? PetStage.juvenile : currentPet.petStage;
  }

  List<PetSpecies> get _filteredSpecies {
    switch (_filterIndex) {
      case 1:
        return PetSpecies.values.where((s) => !s.isPremium).toList();
      case 2:
        return PetSpecies.values.where((s) => s.isPremium).toList();
      default:
        return PetSpecies.values;
    }
  }

  void _onConfirmSelection() {
    final isPro = ref.read(profileProvider).isPro;

    if (_selectedSpecies.isPremium && !isPro) {
      // Open premium upgrade screen
      Navigator.push(
        context,
        AppPageRoute(page: const PremiumScreen()),
      );
      return;
    }

    // Set species
    ref.read(petProvider.notifier).setSpecies(_selectedSpecies);
    final storage = ref.read(storageServiceProvider);
    storage.saveHasSelectedStarterPet(true);
    FeedbackService.levelUp();

    final speciesName = _selectedSpecies.name;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        content: Row(
          children: [
            const Icon(Icons.auto_awesome, color: GameTheme.accentEmerald, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                widget.isStarterSelection
                    ? '$speciesName chosen as your companion! May your daily quests fuel its ascension.'
                    : 'Active companion set to $speciesName.',
              ),
            ),
          ],
        ),
        duration: const Duration(seconds: 3),
      ),
    );

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isPro = ref.watch(profileProvider).isPro;
    final currentPet = ref.watch(petProvider);

    final surfaceColor = isDark ? GameTheme.darkSurface : GameTheme.lightSurface;
    final cardColor = isDark ? GameTheme.darkSurfaceCard : GameTheme.lightSurfaceCard;
    final borderColor = isDark ? GameTheme.darkSurfaceBorder : GameTheme.lightSurfaceBorder;
    final textPrimary = isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary;
    final textSecondary = isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary;

    final speciesColor = _selectedSpecies.baseColor;
    final isLocked = _selectedSpecies.isPremium && !isPro;
    final isCurrentlyActive = currentPet.species == _selectedSpecies;

    return Scaffold(
      backgroundColor: isDark ? GameTheme.darkBackground : GameTheme.lightBackground,
      appBar: AppBar(
        title: Text(
          widget.isStarterSelection ? 'Choose Your Companion' : 'Companion Sanctuary',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: textPrimary,
          ),
        ),
        centerTitle: false,
        actions: [
          if (widget.isStarterSelection)
            TextButton(
              onPressed: () {
                ref.read(storageServiceProvider).saveHasSelectedStarterPet(true);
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
            // Filter Pills
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  _buildFilterTab(0, 'All (${PetSpecies.values.length})'),
                  const SizedBox(width: 8),
                  _buildFilterTab(1, 'Free (${PetSpecies.values.where((s) => !s.isPremium).length})'),
                  const SizedBox(width: 8),
                  _buildFilterTab(2, 'Mythic Pro (${PetSpecies.values.where((s) => s.isPremium).length})'),
                ],
              ),
            ),

            // Scrollable Main Content
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Companion Habitat Stage
                    Container(
                      height: 280,
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: _selectedSpecies.isPremium
                              ? GameTheme.accentGold.withValues(alpha: 0.3)
                              : borderColor,
                          width: _selectedSpecies.isPremium ? 1.4 : 1.0,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: speciesColor.withValues(alpha: isDark ? 0.15 : 0.08),
                            blurRadius: 24,
                            spreadRadius: 2,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Ambient Elemental Ring
                          Container(
                            width: 190,
                            height: 190,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  speciesColor.withValues(alpha: isDark ? 0.30 : 0.18),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),

                          // Ground pedestal shadow
                          Positioned(
                            bottom: 24,
                            child: Container(
                              width: 140,
                              height: 18,
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.35),
                                borderRadius: BorderRadius.circular(70),
                              ),
                            ),
                          ),

                          // Interactive Pet Canvas
                          Center(
                            child: SizedBox(
                              width: 220,
                              height: 220,
                              child: PetCanvas(
                                pet: Pet(
                                  id: 'preview',
                                  name: _selectedSpecies.name,
                                  species: _selectedSpecies,
                                  level: _previewStage.minLevel,
                                  currentXp: 50,
                                ),
                                size: 220,
                              ),
                            ),
                          ),

                          // Top Tier Badge
                          Positioned(
                            top: 12,
                            right: 12,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: _selectedSpecies.isPremium
                                    ? GameTheme.accentGold.withValues(alpha: 0.18)
                                    : GameTheme.accentEmerald.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: _selectedSpecies.isPremium
                                      ? GameTheme.accentGold
                                      : GameTheme.accentEmerald,
                                  width: 1.0,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _selectedSpecies.isPremium
                                        ? Icons.workspace_premium_rounded
                                        : Icons.verified_rounded,
                                    size: 13,
                                    color: _selectedSpecies.isPremium
                                        ? GameTheme.accentGold
                                        : GameTheme.accentEmerald,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    _selectedSpecies.isPremium ? 'MYTHIC PRO' : 'FREE STARTER',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.4,
                                      color: _selectedSpecies.isPremium
                                          ? GameTheme.accentGold
                                          : GameTheme.accentEmerald,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // Top-Left Species Origin Tag
                          Positioned(
                            top: 12,
                            left: 12,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: surfaceColor.withValues(alpha: 0.8),
                                borderRadius: BorderRadius.circular(6),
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
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Stage Evolution Previewer Bar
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
                              onTap: () => setState(() => _previewStage = stage),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                decoration: BoxDecoration(
                                  color: isSelected ? GameTheme.primary : Colors.transparent,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  stage.title,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                                    color: isSelected ? Colors.white : textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Companion Info Card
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
                                  fontWeight: FontWeight.w800,
                                  color: textPrimary,
                                ),
                              ),
                              Text(
                                '${_previewStage.title} (Lv. ${_previewStage.minLevel}+)',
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

                    // Species Horizontal Carousel
                    Text(
                      'ALL COMPANIONS',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),

                    SizedBox(
                      height: 108,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: _filteredSpecies.length,
                        separatorBuilder: (context, index) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final sp = _filteredSpecies[index];
                          final isSelected = sp == _selectedSpecies;
                          final isSpLocked = sp.isPremium && !isPro;

                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedSpecies = sp;
                              });
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: 92,
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? sp.baseColor.withValues(alpha: isDark ? 0.22 : 0.12)
                                    : cardColor,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                    color: isSelected
                                        ? sp.baseColor
                                        : (sp.isPremium
                                            ? GameTheme.accentGold.withValues(alpha: 0.25)
                                            : borderColor),
                                    width: isSelected ? 2.0 : 1.0,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      Container(
                                        width: 48,
                                        height: 48,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: sp.baseColor.withValues(alpha: 0.18),
                                          border: Border.all(
                                            color: isSelected ? sp.baseColor : sp.baseColor.withValues(alpha: 0.35),
                                            width: isSelected ? 1.8 : 1.0,
                                          ),
                                        ),
                                        child: Center(
                                          child: PetFaceAvatar(
                                            species: sp,
                                            size: 42,
                                          ),
                                        ),
                                      ),
                                      if (isSpLocked)
                                        Positioned(
                                          top: 0,
                                          right: 0,
                                          child: Container(
                                            padding: const EdgeInsets.all(2.5),
                                            decoration: const BoxDecoration(
                                              color: GameTheme.accentGold,
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(
                                              Icons.lock_rounded,
                                              size: 10,
                                              color: Colors.black,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    sp.name,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                                      color: isSelected ? textPrimary : textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Companion Faces & Traits Showcase
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'COMPANION FACES & TRAITS',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                            color: textSecondary,
                          ),
                        ),
                        Text(
                          '${PetSpecies.values.length} Species',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: PetSpecies.values.length,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        mainAxisExtent: 74,
                      ),
                      itemBuilder: (context, idx) {
                        final sp = PetSpecies.values[idx];
                        final isSelected = sp == _selectedSpecies;
                        final isSpLocked = sp.isPremium && !isPro;

                        return InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () {
                            setState(() {
                              _selectedSpecies = sp;
                            });
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? sp.baseColor.withValues(alpha: isDark ? 0.20 : 0.10)
                                  : cardColor,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected
                                    ? sp.baseColor
                                    : (sp.isPremium
                                        ? GameTheme.accentGold.withValues(alpha: 0.25)
                                        : borderColor),
                                width: isSelected ? 1.8 : 1.0,
                              ),
                            ),
                            child: Row(
                              children: [
                                Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Container(
                                      width: 48,
                                      height: 48,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: sp.baseColor.withValues(alpha: 0.18),
                                        border: Border.all(
                                          color: isSelected ? sp.baseColor : sp.baseColor.withValues(alpha: 0.35),
                                          width: isSelected ? 1.8 : 1.0,
                                        ),
                                      ),
                                      child: Center(
                                        child: PetFaceAvatar(
                                          species: sp,
                                          size: 42,
                                        ),
                                      ),
                                    ),
                                    if (isSpLocked)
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
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        sp.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: isSelected ? FontWeight.w800 : FontWeight.w700,
                                          color: textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        sp.isPremium ? 'Mythic Pro' : 'Free Starter',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w600,
                                          color: sp.isPremium ? GameTheme.accentGold : GameTheme.accentEmerald,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),

            // Bottom Action Button
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isLocked
                        ? GameTheme.accentGold
                        : (isCurrentlyActive ? GameTheme.darkSurfaceBorder : GameTheme.primary),
                    foregroundColor: isLocked ? Colors.black : Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  onPressed: isCurrentlyActive ? null : _onConfirmSelection,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        isLocked
                            ? Icons.workspace_premium_rounded
                            : (isCurrentlyActive ? Icons.check_circle_rounded : Icons.auto_awesome),
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isLocked
                            ? 'Unlock ${_selectedSpecies.name} with Pro'
                            : (isCurrentlyActive
                                ? 'Already Your Active Companion'
                                : (widget.isStarterSelection
                                    ? 'Adopt ${_selectedSpecies.name}'
                                    : 'Select ${_selectedSpecies.name}')),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterTab(int index, String title) {
    final isSelected = _filterIndex == index;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _filterIndex = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? (isDark ? GameTheme.darkSurfaceCard : Colors.white)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected ? GameTheme.primary : Colors.transparent,
              width: 1.2,
            ),
          ),
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
              color: isSelected
                  ? (isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary)
                  : (isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary),
            ),
          ),
        ),
      ),
    );
  }
}
