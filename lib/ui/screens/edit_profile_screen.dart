import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/game_constants.dart';
import '../../core/theme/game_theme.dart';
import '../../providers/app_providers.dart';
import '../../services/feedback_service.dart';
import '../widgets/pet_face_avatar.dart';
import '../widgets/user_avatar_badge.dart';
import 'avatar_gallery_screen.dart';
import '../widgets/tactile_widgets.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  late final TextEditingController _displayNameCtl;
  late final TextEditingController _handleCtl;
  late final TextEditingController _woodlandTitleCtl;
  late final TextEditingController _companionNameCtl;

  late String _selectedAvatarPreset;
  late PetSpecies _selectedSpecies;
  late int _selectedGoal;

  /// The pet's current style, shown on the species-picker previews so a
  /// species switch previews the look that will carry over.
  late final String? _petAccessoryId;
  late final int? _petAccentColorValue;

  static const _companionOptions = [
    _CompanionSpeciesOption('Red Panda', PetSpecies.redPanda),
    _CompanionSpeciesOption('Forest Fox', PetSpecies.forestFox),
    _CompanionSpeciesOption('Snow Leopard', PetSpecies.snowLeopard),
    _CompanionSpeciesOption('Iron Bear', PetSpecies.ironBear),
  ];



  static const _woodlandTitleSuggestions = [
    'Mindful Pathfinder',
    'Early Bird',
    'Steadfast Wanderer',
    'Quiet Forest Sage',
    'Daily Habit Hero',
    'Woodland Guardian',
  ];

  @override
  void initState() {
    super.initState();
    final profile = ref.read(profileProvider);
    final pet = ref.read(petProvider);

    _displayNameCtl = TextEditingController(text: profile.effectiveDisplayName);
    _handleCtl = TextEditingController(
      text: profile.effectiveHandle.replaceFirst('@', ''),
    );
    _woodlandTitleCtl = TextEditingController(text: profile.woodlandTitle);
    _companionNameCtl = TextEditingController(text: pet.name);

    _selectedAvatarPreset =
        UserAvatarBadge.findPreset(profile.avatarPreset)?.id ??
        UserAvatarBadge.presets.first.id;
    _selectedSpecies = pet.species;
    _selectedGoal = profile.dailyRitualGoal;
    _petAccessoryId = pet.equippedAccessoryId;
    _petAccentColorValue = pet.accentColorValue;
  }

  @override
  void dispose() {
    _displayNameCtl.dispose();
    _handleCtl.dispose();
    _woodlandTitleCtl.dispose();
    _companionNameCtl.dispose();
    super.dispose();
  }

  bool get _isDark => Theme.of(context).brightness == Brightness.dark;
  bool _isSaving = false;

  void _save() {
    if (_isSaving) return;
    _isSaving = true;
    FocusManager.instance.primaryFocus?.unfocus();
    final storage = ref.read(storageServiceProvider);
    final profile = ref.read(profileProvider);
    final pet = ref.read(petProvider);

    final cleanDisplay = _displayNameCtl.text.trim().isNotEmpty
        ? _displayNameCtl.text.trim()
        : profile.effectiveDisplayName;

    final cleanHandle = _handleCtl.text.trim().isNotEmpty
        ? '@${_handleCtl.text.trim().replaceAll('@', '')}'
        : profile.effectiveHandle;

    final cleanTitle = _woodlandTitleCtl.text.trim().isNotEmpty
        ? _woodlandTitleCtl.text.trim()
        : profile.woodlandTitle;

    final cleanPetName = _companionNameCtl.text.trim().isNotEmpty
        ? _companionNameCtl.text.trim()
        : pet.name;

    // 1. Update Profile
    final updatedProfile = profile.copyWith(
      username: cleanDisplay,
      displayName: cleanDisplay,
      handle: cleanHandle,
      woodlandTitle: cleanTitle,
      avatarPreset: _selectedAvatarPreset,
      dailyRitualGoal: _selectedGoal,
    );
    storage.saveProfile(updatedProfile);
    ref.read(profileProvider.notifier).reload(updatedProfile);

    // 2. Update Pet (Species & Name)
    final updatedPet = pet.copyWith(
      name: cleanPetName,
      species: _selectedSpecies,
    );
    storage.savePet(updatedPet);
    ref.read(petProvider.notifier).reload(updatedPet);
    ref.invalidate(liveLeaderboardProvider);

    // 3. Trigger Async Sync
    ref.read(syncServiceProvider).backupUserData(
      profile: updatedProfile,
      pet: updatedPet,
      habits: ref.read(habitsProvider),
    );

    FeedbackService.levelUp();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('Profile and companion updated successfully!'),
        duration: Duration(seconds: 2),
      ),
    );

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final bg = GameTheme.canvasOf(_isDark);
    final surfaceCard = GameTheme.surfaceElevatedOf(_isDark);
    final textPrimary = GameTheme.textPrimaryOf(_isDark);
    final textSecondary = GameTheme.textSecondaryOf(_isDark);
    final borderSubtle = GameTheme.borderOf(_isDark);
    final primaryCol = GameTheme.primaryOf(_isDark);
    final onPrimaryCol = GameTheme.onPrimaryOf(_isDark);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: textPrimary),
          tooltip: 'Back',
          onPressed: () {
            FeedbackService.lightTap();
            Navigator.pop(context);
          },
        ),
        title: Text(
          'Edit Profile',
          style: TextStyle(
            fontFamily: GameTextStyles.displayFamily,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            color: textPrimary,
          ),
        ),
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: TextButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.check_rounded, size: 18),
              label: const Text(
                'Save',
                style: TextStyle(
                  fontFamily: GameTextStyles.bodyFamily,
                  fontWeight: FontWeight.w700,
                  fontSize: 14.5,
                ),
              ),
              style: TextButton.styleFrom(
                foregroundColor: onPrimaryCol,
                backgroundColor: primaryCol,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(GameRadius.pill),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            28 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Avatar Selector Section ──────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: _buildSectionLabel('PROFILE AVATAR', textSecondary),
                  ),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () async {
                      FeedbackService.lightTap();
                      final chosen = await Navigator.push<String>(
                        context,
                        GameTheme.smoothRoute(
                          AvatarGalleryScreen(
                            selectedPresetId: _selectedAvatarPreset,
                          ),
                        ),
                      );
                      if (chosen != null && mounted) {
                        setState(() => _selectedAvatarPreset = chosen);
                      }
                    },
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                          'Show more',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: GameTextStyles.bodyFamily,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: primaryCol,
                          ),
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 16,
                          color: primaryCol,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  children: [
                    _buildAvatarPreview(),
                    const SizedBox(height: 14),
                    Text(
                      'Choose profile avatar',
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Builder(
                      builder: (context) {
                        final base4 = UserAvatarBadge.presets.take(4).toList();
                        final activeOpt =
                            UserAvatarBadge.findPreset(_selectedAvatarPreset);
                        final visible = (activeOpt != null &&
                                !base4.any((b) => b.id == activeOpt.id))
                            ? [activeOpt, ...base4.take(3)]
                            : base4;

                        return Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: visible.map((preset) {
                            final isSelected =
                                _selectedAvatarPreset == preset.id;
                            return Expanded(
                              child: GestureDetector(
                              onTap: () {
                                FeedbackService.lightTap();
                                setState(() {
                                  _selectedAvatarPreset = preset.id;
                                });
                              },
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    padding: const EdgeInsets.all(3),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: isSelected
                                            ? primaryCol
                                            : Colors.transparent,
                                        width: 2.2,
                                      ),
                                    ),
                                    child: UserAvatarBadge(
                                      presetId: preset.id,
                                      size: 46,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    preset.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: GameTextStyles.bodyFamily,
                                      fontSize: 10.5,
                                      fontWeight: isSelected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: isSelected
                                          ? primaryCol
                                          : textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ),

                  ],
                ),
              ),

              const SizedBox(height: 22),

              // ── Active Companion Section ────────────────────────────────
              _buildSectionLabel('ACTIVE COMPANION', textSecondary),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Switch Species',
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: _companionOptions.map((comp) {
                        final isSelected = _selectedSpecies == comp.species;
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: TactileCard(
                              isSelected: isSelected,
                              onTap: () {
                                FeedbackService.lightTap();
                                setState(() {
                                  _selectedSpecies = comp.species;
                                });
                              },
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  PetFaceAvatar(
                                    species: comp.species,
                                    size: 38,
                                    accessoryId: _petAccessoryId,
                                    accentColorValue: _petAccentColorValue,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    comp.label.split(' ').first,
                                    style: TextStyle(
                                      fontFamily: GameTextStyles.bodyFamily,
                                      fontSize: 11.5,
                                      fontWeight: isSelected
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                      color: isSelected
                                          ? primaryCol
                                          : textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    _buildTextField(
                      controller: _companionNameCtl,
                      label: 'Companion Name',
                      hint: 'e.g. Bruno, Luna, Mochi',
                      textPrimary: textPrimary,
                      textSecondary: textSecondary,
                      surfaceCard: surfaceCard,
                      borderSubtle: borderSubtle,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              // ── Profile Details Section ─────────────────────────────────
              _buildSectionLabel('PROFILE DETAILS', textSecondary),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTextField(
                      controller: _displayNameCtl,
                      label: 'Display Name',
                      hint: 'Your name in Pawkets',
                      maxLength: 30,
                      textPrimary: textPrimary,
                      textSecondary: textSecondary,
                      surfaceCard: surfaceCard,
                      borderSubtle: borderSubtle,
                    ),
                    const SizedBox(height: 12),
                    _buildTextField(
                      controller: _handleCtl,
                      label: 'Handle',
                      hint: 'username',
                      prefixText: '@',
                      maxLength: 20,
                      textPrimary: textPrimary,
                      textSecondary: textSecondary,
                      surfaceCard: surfaceCard,
                      borderSubtle: borderSubtle,
                    ),
                    const SizedBox(height: 12),
                    _buildTextField(
                      controller: _woodlandTitleCtl,
                      label: 'Bio / Woodland Title',
                      hint: 'e.g. Mindful Pathfinder',
                      maxLength: 40,
                      textPrimary: textPrimary,
                      textSecondary: textSecondary,
                      surfaceCard: surfaceCard,
                      borderSubtle: borderSubtle,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _woodlandTitleSuggestions.map((title) {
                        final isChosen = _woodlandTitleCtl.text.trim() == title;
                        return GestureDetector(
                          onTap: () {
                            FeedbackService.lightTap();
                            setState(() => _woodlandTitleCtl.text = title);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: isChosen
                                  ? primaryCol
                                  : GameTheme.surfaceOf(_isDark),
                              borderRadius:
                                  BorderRadius.circular(GameRadius.pill),
                              border: Border.all(
                                color: isChosen ? primaryCol : borderSubtle,
                                width: 0.9,
                              ),
                            ),
                            child: Text(
                              title,
                              style: TextStyle(
                                fontFamily: GameTextStyles.bodyFamily,
                                fontSize: 11.5,
                                fontWeight: isChosen
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                color: isChosen ? onPrimaryCol : textSecondary,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              // ── Daily Ritual Goal Section ───────────────────────────────
              _buildSectionLabel('DAILY RITUAL TARGET', textSecondary),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Daily Habits Goal: $_selectedGoal habits per day',
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Target number of rituals you aim to complete each day.',
                      style: TextStyle(
                        fontFamily: GameTextStyles.bodyFamily,
                        fontSize: 12,
                        color: textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [3, 4, 5, 7, 10].map((goal) {
                        final isSelected = _selectedGoal == goal;
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: TactileCard(
                              isSelected: isSelected,
                              onTap: () {
                                FeedbackService.lightTap();
                                setState(() => _selectedGoal = goal);
                              },
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                '$goal',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: GameTextStyles.monoFamily,
                                  fontSize: 13,
                                  fontWeight: isSelected
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                  color: isSelected ? primaryCol : textPrimary,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),


              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarPreview() {
    return Container(
      width: 82,
      height: 82,
      decoration: BoxDecoration(
        color: GameTheme.primarySurfaceOf(_isDark),
        shape: BoxShape.circle,
        border: Border.all(
          color: GameTheme.primaryOf(_isDark),
          width: 2.2,
        ),
      ),
      alignment: Alignment.center,
      child: UserAvatarBadge(
        presetId: _selectedAvatarPreset,
        size: 72,
      ),
    );
  }

  Widget _buildSectionLabel(String title, Color textSecondary) {
    return Text(
      title,
      style: TextStyle(
        fontFamily: GameTextStyles.monoFamily,
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.6,
        color: textSecondary,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required Color textPrimary,
    required Color textSecondary,
    required Color surfaceCard,
    required Color borderSubtle,
    String? prefixText,
    int? maxLength,
  }) {
    final primaryCol = GameTheme.primaryOf(_isDark);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: GameTextStyles.bodyFamily,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: textSecondary,
          ),
        ),
        const SizedBox(height: 5),
        TextField(
          controller: controller,
          maxLength: maxLength,
          scrollPadding: const EdgeInsets.only(bottom: 140),
          style: TextStyle(
            fontFamily: GameTextStyles.bodyFamily,
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
            color: textPrimary,
          ),
          decoration: InputDecoration(
            hintText: hint,
            prefixText: prefixText,
            prefixStyle: TextStyle(
              fontFamily: GameTextStyles.bodyFamily,
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
            hintStyle: TextStyle(
              fontFamily: GameTextStyles.bodyFamily,
              fontSize: 14,
              color: textSecondary.withValues(alpha: 0.5),
            ),
            counterText: '',
            filled: true,
            fillColor: GameTheme.surfaceOf(_isDark),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(GameRadius.md),
              borderSide: BorderSide(color: borderSubtle, width: 1.0),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(GameRadius.md),
              borderSide: BorderSide(color: borderSubtle, width: 1.0),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(GameRadius.md),
              borderSide: BorderSide(
                color: primaryCol,
                width: 1.8,
              ),
            ),
          ),
          onChanged: (_) => setState(() {}),
        ),
      ],
    );
  }
}

class _CompanionSpeciesOption {
  final String label;
  final PetSpecies species;

  const _CompanionSpeciesOption(this.label, this.species);
}


