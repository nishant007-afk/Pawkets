import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/game_constants.dart';
import '../../core/theme/game_theme.dart';
import '../../models/habit.dart';
import '../../models/pet.dart';
import '../../providers/app_providers.dart';
import '../widgets/pet_canvas.dart';
import 'main_navigation_screen.dart';

class OnboardingFlowScreen extends ConsumerStatefulWidget {
  const OnboardingFlowScreen({super.key});

  @override
  ConsumerState<OnboardingFlowScreen> createState() =>
      _OnboardingFlowScreenState();
}

class _OnboardingFlowScreenState extends ConsumerState<OnboardingFlowScreen> {
  final PageController _pageController = PageController();
  int _step = 0;
  PetSpecies _selected = PetSpecies.ironBear;
  late final TextEditingController _name;
  bool _reminder = true;
  TimeOfDay _time = const TimeOfDay(hour: 20, minute: 0);
  final Set<int> _starter = {0, 1, 2};

  final List<_Comp> _companions = const [
    _Comp(PetSpecies.redPanda, 'Calm and steady'),
    _Comp(PetSpecies.forestFox, 'Curious and quick'),
    _Comp(PetSpecies.snowLeopard, 'Quiet and focused'),
    _Comp(PetSpecies.ironBear, 'Grounded and tough'),
  ];

  static String _defaultNameFor(PetSpecies s) {
    switch (s) {
      case PetSpecies.redPanda:
        return 'Mochi';
      case PetSpecies.forestFox:
        return 'Koda';
      case PetSpecies.snowLeopard:
        return 'Nori';
      case PetSpecies.ironBear:
        return 'Bruno';
    }
  }

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: _defaultNameFor(_selected));
  }

  @override
  void dispose() {
    _pageController.dispose();
    _name.dispose();
    super.dispose();
  }

  void _go(int step) {
    setState(() => _step = step);
    _pageController.animateToPage(
      step,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  String _timeStr() =>
      '${_time.hour.toString().padLeft(2, '0')}:${_time.minute.toString().padLeft(2, '0')}';

  Route<void> _homeRoute() {
    return PageRouteBuilder<void>(
      opaque: true,
      transitionDuration: const Duration(milliseconds: 320),
      reverseTransitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (_, __, ___) => const MainNavigationScreen(),
      transitionsBuilder: (_, anim, __, child) {
        final curved = CurvedAnimation(
          parent: anim,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.04, 0),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  Future<void> _finish() async {
    final storage = ref.read(storageServiceProvider);
    final petName = _name.text.trim().isEmpty
        ? _defaultNameFor(_selected)
        : _name.text.trim();
    ref.read(petProvider.notifier).setSpecies(_selected);
    ref.read(petProvider.notifier).rename(petName);
    await storage.saveHasSelectedStarterPet(true);
    await storage.saveHasSeenTutorial(true);
    await storage.saveDailyReminders(_reminder);
    await storage.saveDailyReminderTime(_timeStr());

    final categories = ref.read(categoriesProvider);
    CategoryItem cat(String name) => categories.firstWhere(
      (c) =>
          c.name.toLowerCase() == name.toLowerCase() ||
          c.id.toLowerCase() == name.toLowerCase(),
      orElse: () => categories.first,
    );
    final habitsNotifier = ref.read(habitsProvider.notifier);
    final existing = ref.read(habitsProvider);
    final templates = const [
      _Starter(
        'Hydration',
        'health',
        RoutinePlacement.morning,
        30,
        Icons.water_drop_outlined,
      ),
      _Starter(
        'Reading',
        'focus',
        RoutinePlacement.evening,
        30,
        Icons.menu_book_outlined,
      ),
      _Starter(
        'Quick Walk',
        'fitness',
        RoutinePlacement.afternoon,
        30,
        Icons.directions_run_outlined,
      ),
    ];
    for (int i = 0; i < templates.length; i++) {
      if (!_starter.contains(i)) continue;
      final t = templates[i];
      Habit? found;
      for (final h in existing) {
        if (h.title.toLowerCase() == t.title.toLowerCase()) {
          found = h;
          break;
        }
      }
      if (found != null) {
        if (found.isArchived) habitsNotifier.toggleArchiveHabit(found.id);
      } else {
        habitsNotifier.addHabit(
          title: t.title,
          category: cat(t.category),
          frequency: HabitFrequency.daily,
          routinePlacement: t.placement,
          xpReward: t.xp,
          iconCodePoint: t.icon.codePoint,
          reminderEnabled: _reminder,
          reminderTime: _timeStr(),
        );
      }
    }
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(_homeRoute(), (r) => false);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? GameTheme.darkBackground : GameTheme.lightBackground;
    final surface = isDark
        ? GameTheme.darkSurfaceCard
        : GameTheme.lightSurfaceCard;
    final border = isDark
        ? GameTheme.darkSurfaceBorder
        : GameTheme.lightSurfaceBorder;
    final textPrimary = isDark
        ? GameTheme.darkTextPrimary
        : GameTheme.lightTextPrimary;
    final textSecondary = isDark
        ? GameTheme.darkTextSecondary
        : GameTheme.lightTextSecondary;
    final accent = isDark ? const Color(0xFF58B37C) : const Color(0xFF1B4332);

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 40,
                    child: _step > 0
                        ? IconButton(
                            icon: const Icon(Icons.arrow_back),
                            onPressed: () => _go(_step - 1),
                          )
                        : const SizedBox(),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: BorderRadius.circular(GameRadius.xl),
                      border: Border.all(color: border),
                    ),
                    child: Text(
                      '${_step + 1} / 3',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(GameRadius.sm),
                      child: LinearProgressIndicator(
                        value: (_step + 1) / 3,
                        minHeight: 6,
                        backgroundColor: border,
                        color: accent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _step1(
                    isDark,
                    surface,
                    border,
                    textPrimary,
                    textSecondary,
                    accent,
                  ),
                  _step2(
                    isDark,
                    surface,
                    border,
                    textPrimary,
                    textSecondary,
                    accent,
                  ),
                  _step3(
                    isDark,
                    surface,
                    border,
                    textPrimary,
                    textSecondary,
                    accent,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _step1(
    bool isDark,
    Color surface,
    Color border,
    Color textPrimary,
    Color textSecondary,
    Color accent,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Choose your companion',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: textPrimary,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Pick who you\'d like by your side.',
            style: TextStyle(fontSize: 14, color: textSecondary, height: 1.4),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: GridView.builder(
              itemCount: _companions.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.88,
              ),
              itemBuilder: (_, i) {
                final c = _companions[i];
                final selected = c.species == _selected;
                return InkWell(
                  borderRadius: BorderRadius.circular(GameRadius.lg),
                  onTap: () => setState(() {
                    _selected = c.species;
                    _name.text = _defaultNameFor(c.species);
                    _name.selection = TextSelection.collapsed(
                      offset: _name.text.length,
                    );
                  }),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: selected
                          ? (isDark
                                ? const Color(0xFF192921)
                                : const Color(0xFFE7F1EA))
                          : surface,
                      borderRadius: BorderRadius.circular(GameRadius.lg),
                      border: Border.all(
                        color: selected ? accent : border,
                        width: selected ? 1.5 : 1,
                      ),
                    ),
                    child: Stack(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Center(
                              child: Container(
                                width: 72,
                                height: 72,
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFF26302B)
                                      : const Color(0xFFEFECE4),
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: PetFaceAvatar(
                                    species: c.species,
                                    size: 56,
                                  ),
                                ),
                              ),
                            ),
                            const Spacer(),
                            Text(
                              c.species.name,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              c.subtitle,
                              style: TextStyle(
                                fontSize: 12,
                                color: textSecondary,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                        if (selected)
                          Positioned(
                            top: 0,
                            right: 0,
                            child: Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                color: accent,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.check,
                                size: 14,
                                color: isDark
                                    ? const Color(0xFF0E1511)
                                    : Colors.white,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: () {
              _name.text = _defaultNameFor(_selected);
              _name.selection = TextSelection.collapsed(
                offset: _name.text.length,
              );
              _go(1);
            },
            child: const Text('Continue'),
          ),
          const SizedBox(height: 6),
          Center(
            child: TextButton(
              onPressed: () =>
                  Navigator.of(context).pushReplacement(_homeRoute()),
              child: Text(
                'I already have an account',
                style: TextStyle(
                  color: textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _step2(
    bool isDark,
    Color surface,
    Color border,
    Color textPrimary,
    Color textSecondary,
    Color accent,
  ) {
    final suggestions = const ['Mochi', 'Koda', 'Nori', 'Bruno'];
    final name = _name.text.trim();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Give them a name',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: textPrimary,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Something you\'ll like seeing every day.',
            style: TextStyle(fontSize: 14, color: textSecondary),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(GameRadius.lg),
              border: Border.all(color: border),
            ),
            child: Row(
              children: [
                PetFaceAvatar(species: _selected, size: 72),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name.isEmpty ? _defaultNameFor(_selected) : name,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${_selected.name} · Level 1',
                        style: TextStyle(fontSize: 13, color: textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _name,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Name',
              floatingLabelBehavior: FloatingLabelBehavior.auto,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(GameRadius.md),
              ),
              suffixIcon: _name.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _name.clear();
                        setState(() {});
                      },
                    ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: suggestions.map((s) {
              final sel = _name.text.trim() == s;
              return ChoiceChip(
                label: Text(s),
                selected: sel,
                showCheckmark: false,
                onSelected: (_) {
                  _name.text = s;
                  _name.selection = TextSelection.collapsed(offset: s.length);
                  setState(() {});
                },
                selectedColor: accent.withValues(alpha: isDark ? 0.18 : 0.10),
                backgroundColor: surface,
                side: BorderSide(
                  color: sel ? accent : border,
                  width: sel ? 1.5 : 1,
                ),
                labelStyle: TextStyle(
                  color: sel ? accent : textPrimary,
                  fontWeight: FontWeight.w600,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(GameRadius.xl),
                ),
              );
            }).toList(),
          ),
          const Spacer(),
          ElevatedButton(
            onPressed: _name.text.trim().isEmpty ? null : () => _go(2),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
  }

  Widget _step3(
    bool isDark,
    Color surface,
    Color border,
    Color textPrimary,
    Color textSecondary,
    Color accent,
  ) {
    final starters = const [
      _StarterUi(
        'Hydration',
        'Health · Morning · +30 XP',
        Icons.water_drop_outlined,
      ),
      _StarterUi(
        'Reading',
        'Focus · Evening · +30 XP',
        Icons.menu_book_outlined,
      ),
      _StarterUi(
        'Quick Walk',
        'Fitness · Afternoon · +30 XP',
        Icons.directions_run_outlined,
      ),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Start small',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: textPrimary,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Pick a few habits to begin with. You can change them later.',
            style: TextStyle(fontSize: 14, color: textSecondary, height: 1.4),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: ListView(
              children: [
                ...List.generate(starters.length, (i) {
                  final s = starters[i];
                  final sel = _starter.contains(i);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Material(
                      color: surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(GameRadius.lg),
                        side: BorderSide(
                          color: sel ? accent : border,
                          width: sel ? 1.5 : 1,
                        ),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(GameRadius.lg),
                        onTap: () => setState(
                          () => sel ? _starter.remove(i) : _starter.add(i),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(GameRadius.md),
                                ),
                                child: Icon(s.icon, color: accent),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.title,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      s.subtitle,
                                      style: TextStyle(
                                        color: textSecondary,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Checkbox(
                                value: sel,
                                onChanged: (v) => setState(
                                  () => v == true
                                      ? _starter.add(i)
                                      : _starter.remove(i),
                                ),
                                activeColor: accent,
                                checkColor: isDark
                                    ? const Color(0xFF0E1511)
                                    : Colors.white,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
                Container(
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(GameRadius.lg),
                    border: Border.all(color: border),
                  ),
                  child: ListTile(
                    leading: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(GameRadius.md),
                      ),
                      child: Icon(Icons.notifications_none, color: accent),
                    ),
                    title: Text(
                      'Daily reminder',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      _reminder ? 'Every day at ${_timeStr()}' : 'Off',
                      style: TextStyle(color: textSecondary),
                    ),
                    trailing: Switch(
                      value: _reminder,
                      onChanged: (v) => setState(() => _reminder = v),
                    ),
                    onTap: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: _time,
                        builder: (ctx, child) => MediaQuery(
                          data: MediaQuery.of(ctx)
                              .copyWith(alwaysUse24HourFormat: true),
                          child: child!,
                        ),
                      );
                      if (picked != null) setState(() => _time = picked);
                    },
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton(onPressed: _finish, child: const Text('Let\'s go')),
        ],
      ),
    );
  }
}

class _Comp {
  final PetSpecies species;
  final String subtitle;
  const _Comp(this.species, this.subtitle);
}

class _StarterUi {
  final String title;
  final String subtitle;
  final IconData icon;
  const _StarterUi(this.title, this.subtitle, this.icon);
}

class _Starter {
  final String title;
  final String category;
  final RoutinePlacement placement;
  final int xp;
  final IconData icon;
  const _Starter(this.title, this.category, this.placement, this.xp, this.icon);
}
