import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/game_constants.dart';
import '../../core/theme/game_theme.dart';
import '../../models/habit.dart';
import '../../models/pet.dart';
import '../../providers/app_providers.dart';
import '../widgets/pet_canvas.dart';
import '../widgets/app_page_route.dart';
import 'main_navigation_screen.dart';

class OnboardingFlowScreen extends ConsumerStatefulWidget {
  const OnboardingFlowScreen({super.key});

  @override
  ConsumerState<OnboardingFlowScreen> createState() => _OnboardingFlowScreenState();
}

class _OnboardingFlowScreenState extends ConsumerState<OnboardingFlowScreen> {
  final PageController _pageController = PageController();
  int _step = 0;
  PetSpecies _selectedSpecies = PetSpecies.redPanda;
  late final TextEditingController _nameController;
  final Set<String> _selectedStarterHabitIds = {};

  static const List<_StarterHabitTemplate> _starterHabits = [
    _StarterHabitTemplate(id: 'drink_water', title: 'Drink 8 glasses of water', categoryId: 'health', xp: 10),
    _StarterHabitTemplate(id: 'walk', title: '10-minute walk', categoryId: 'fitness', xp: 15),
    _StarterHabitTemplate(id: 'read', title: 'Read for 15 minutes', categoryId: 'focus', xp: 20),
    _StarterHabitTemplate(id: 'meditate', title: 'Meditate for 5 minutes', categoryId: 'mind', xp: 15),
    _StarterHabitTemplate(id: 'sleep', title: 'Sleep before 11 PM', categoryId: 'discipline', xp: 20),
    _StarterHabitTemplate(id: 'journal', title: 'Write a short journal entry', categoryId: 'mind', xp: 10),
  ];

  @override
  void initState() {
    super.initState();
    final pet = ref.read(petProvider);
    _selectedSpecies = pet.species;
    _nameController = TextEditingController(text: pet.name.trim().isEmpty ? _selectedSpecies.name : pet.name);
  }

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  void _next() {
    FocusScope.of(context).unfocus();
    if (_step == 0) {
      // keep name in sync with chosen species if still default-ish
      final currentName = _nameController.text.trim();
      if (currentName.isEmpty || currentName == ref.read(petProvider).name) {
        _nameController.text = _selectedSpecies.name;
      }
    }
    if (_step < 2) {
      setState(() => _step += 1);
      _pageController.animateToPage(_step, duration: const Duration(milliseconds: 260), curve: Curves.easeOutCubic);
    } else {
      _finish();
    }
  }

  void _back() {
    FocusScope.of(context).unfocus();
    if (_step > 0) {
      setState(() => _step -= 1);
      _pageController.animateToPage(_step, duration: const Duration(milliseconds: 240), curve: Curves.easeOutCubic);
    }
  }

  Future<void> _finish() async {
    final storage = ref.read(storageServiceProvider);
    final name = _nameController.text.trim().isEmpty ? _selectedSpecies.name : _nameController.text.trim();

    ref.read(petProvider.notifier).setSpecies(_selectedSpecies);
    ref.read(petProvider.notifier).rename(name);
    await storage.saveHasSelectedStarterPet(true);
    await storage.saveHasSeenTutorial(true); // onboarding supersedes tutorial for first-time flow

    final habits = ref.read(habitsProvider);
    final categories = ref.read(categoriesProvider);
    if (habits.isEmpty && _selectedStarterHabitIds.isNotEmpty) {
      for (final template in _starterHabits.where((t) => _selectedStarterHabitIds.contains(t.id))) {
        final cat = categories.firstWhere(
          (c) => c.id == template.categoryId,
          orElse: () => categories.first,
        );
        ref.read(habitsProvider.notifier).addHabit(
              title: template.title,
              category: cat,
              frequency: HabitFrequency.daily,
              xpReward: template.xp,
            );
      }
    }

    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      AppPageRoute(page: const MainNavigationScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary;
    final textSecondary = isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary;
    final surface = isDark ? GameTheme.darkSurfaceCard : GameTheme.lightSurfaceCard;
    final border = isDark ? GameTheme.darkSurfaceBorder : GameTheme.lightSurfaceBorder;

    final titles = const ['Companion Selection', 'Name Your Companion', 'Starter Habits'];
    final canContinue = _step != 1 || _nameController.text.trim().isNotEmpty;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (_step > 0)
                        IconButton(
                          onPressed: _back,
                          icon: const Icon(Icons.arrow_back_rounded),
                        )
                      else
                        const SizedBox(width: 48, height: 48),
                      Expanded(
                        child: Text(
                          'Step ${_step + 1} / 3',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: textSecondary, letterSpacing: 0.6),
                        ),
                      ),
                      TextButton(
                        onPressed: _finish,
                        child: const Text('Skip'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  LinearProgressIndicator(
                    value: (_step + 1) / 3,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(8),
                    backgroundColor: border,
                    color: GameTheme.primary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    titles[_step],
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: textPrimary, letterSpacing: -0.5),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _step == 0
                        ? 'Choose a companion to begin your journey.'
                        : _step == 1
                            ? 'Give your companion a name you\'ll love.'
                            : 'Pick a few starter habits to get momentum (optional).',
                    style: TextStyle(fontSize: 13.5, color: textSecondary, height: 1.35),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _buildCompanionStep(isDark, textPrimary, textSecondary, surface, border),
                  _buildNameStep(isDark, textPrimary, textSecondary, surface, border),
                  _buildStarterHabitsStep(isDark, textPrimary, textSecondary, surface, border),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: canContinue ? _next : null,
                  child: Text(_step == 2 ? 'Get Started' : 'Continue'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompanionStep(bool isDark, Color textPrimary, Color textSecondary, Color surface, Color border) {
    final isPro = ref.watch(profileProvider).isPro;
    final choices = PetSpecies.values.where((s) => !s.isPremium || isPro).toList();
    if (!choices.contains(_selectedSpecies)) {
      _selectedSpecies = choices.first;
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      children: [
        Container(
          height: 220,
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: border),
          ),
          child: Center(
            child: PetCanvas(
              pet: Pet(
                id: 'preview',
                name: _selectedSpecies.name,
                species: _selectedSpecies,
                level: PetStage.adult.minLevel,
                currentXp: 0,
              ),
              size: 180,
            ),
          ),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: choices.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 0.92,
          ),
          itemBuilder: (context, i) {
            final sp = choices[i];
            final selected = sp == _selectedSpecies;
            return InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => setState(() => _selectedSpecies = sp),
              child: Container(
                decoration: BoxDecoration(
                  color: selected ? sp.baseColor.withValues(alpha: isDark ? 0.22 : 0.12) : surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: selected ? sp.baseColor : border, width: selected ? 1.8 : 1),
                ),
                padding: const EdgeInsets.all(8),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    PetFaceAvatar(species: sp, size: 40),
                    const SizedBox(height: 6),
                    Text(
                      sp.name,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, fontWeight: selected ? FontWeight.w800 : FontWeight.w600, color: textPrimary),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 8),
        Text(
          'You can unlock more companions later in the Sanctuary.',
          style: TextStyle(fontSize: 12, color: textSecondary),
        ),
      ],
    );
  }

  Widget _buildNameStep(bool isDark, Color textPrimary, Color textSecondary, Color surface, Color border) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      children: [
        Center(
          child: PetCanvas(
            pet: Pet(
              id: 'preview',
              name: _nameController.text.trim().isEmpty ? _selectedSpecies.name : _nameController.text.trim(),
              species: _selectedSpecies,
              level: 1,
              currentXp: 0,
            ),
            size: 160,
          ),
        ),
        const SizedBox(height: 16),
        Text('COMPANION NAME', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.8, color: textSecondary)),
        const SizedBox(height: 8),
        TextField(
          controller: _nameController,
          maxLength: 18,
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'e.g. ${_selectedSpecies.name}',
            filled: true,
            fillColor: surface,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: border)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: border)),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            ActionChip(
              label: Text(_selectedSpecies.name),
              onPressed: () => setState(() => _nameController.text = _selectedSpecies.name),
            ),
            ActionChip(
              label: const Text('Mochi'),
              onPressed: () => setState(() => _nameController.text = 'Mochi'),
            ),
            ActionChip(
              label: const Text('Nova'),
              onPressed: () => setState(() => _nameController.text = 'Nova'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStarterHabitsStep(bool isDark, Color textPrimary, Color textSecondary, Color surface, Color border) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: border)),
          child: Row(
            children: [
              const Icon(Icons.auto_awesome_rounded, color: GameTheme.accentGold, size: 18),
              const SizedBox(width: 8),
              Expanded(child: Text('Choose a few starter habits. You can add or edit them anytime.', style: TextStyle(fontSize: 12.5, color: textSecondary))),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ..._starterHabits.map((t) {
          final selected = _selectedStarterHabitIds.contains(t.id);
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: selected ? GameTheme.primary.withValues(alpha: 0.10) : surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: selected ? GameTheme.primary : border),
            ),
            child: CheckboxListTile(
              value: selected,
              onChanged: (v) => setState(() {
                if (v == true) {
                  _selectedStarterHabitIds.add(t.id);
                } else {
                  _selectedStarterHabitIds.remove(t.id);
                }
              }),
              activeColor: GameTheme.primary,
              title: Text(t.title, style: TextStyle(fontWeight: FontWeight.w700, color: textPrimary)),
              subtitle: Text('+${t.xp} XP · Daily', style: TextStyle(color: textSecondary)),
              controlAffinity: ListTileControlAffinity.leading,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          );
        }),
      ],
    );
  }
}

class _StarterHabitTemplate {
  final String id;
  final String title;
  final String categoryId;
  final int xp;
  const _StarterHabitTemplate({required this.id, required this.title, required this.categoryId, required this.xp});
}
