import 'dart:math' as math;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme/game_theme.dart';
import '../../models/habit.dart';
import '../../models/pet.dart';
import '../../providers/app_providers.dart';
import '../widgets/pet_canvas.dart';
import '../widgets/app_page_route.dart';
import 'pet_sanctuary_screen.dart';
import 'create_habit_page.dart';
import '../../services/feedback_service.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  final VoidCallback onNavigateToHabits;
  const DashboardScreen({super.key, required this.onNavigateToHabits});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen>
    with TickerProviderStateMixin {
  bool _showCompleted = true;
  late final AnimationController _idleCtrl;
  late final AnimationController _wiggleCtrl;
  late final AnimationController _feedCtrl;
  late final AnimationController _yumCtrl;
  late final AnimationController _burstCtrl;
  late final AnimationController _evolveCtrl;
  Timer? _wiggleTimer;

  double _ringFrom = 0.0;
  double _ringTo = 0.0;
  int _ringTweenKey = 0;
  int _lastYumXp = 30;
  bool _feeding = false;
  bool _showTutorial = false;
  int _tutorialStep = 0;
  final GlobalKey _habitatKey = GlobalKey();
  final GlobalKey _feedKey = GlobalKey();
  final GlobalKey _gardenKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _idleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);
    _wiggleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _feedCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _yumCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _burstCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _evolveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final storage = ref.read(storageServiceProvider);
      if (!storage.loadHomeTutorialSeen()) {
        setState(() {
          _showTutorial = true;
          _tutorialStep = 0;
        });
      }
    });
    // periodic playful wiggle when treats ready
    _wiggleTimer = Timer.periodic(const Duration(milliseconds: 3200), (_) {
      if (!mounted) return;
      final canFeed = ref.read(petProvider).availableFoodXp > 0;
      if (canFeed && !_feeding) {
        _wiggleCtrl.forward(from: 0);
      }
    });
  }

  @override
  void dispose() {
    _wiggleTimer?.cancel();
    _idleCtrl.dispose();
    _wiggleCtrl.dispose();
    _feedCtrl.dispose();
    _yumCtrl.dispose();
    _burstCtrl.dispose();
    _evolveCtrl.dispose();
    super.dispose();
  }

  void _completeHabit(Habit habit) {
    if (habit.isCompletedToday) {
      ref.read(habitsProvider.notifier).toggleHabit(habit.id);
      return;
    }
    FeedbackService.habitComplete();
    ref.read(habitsProvider.notifier).toggleHabit(habit.id);
    final banked = ref.read(petProvider).availableFoodXp;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: const Duration(milliseconds: 2200),
        content: Text(
          'Habit completed (+${habit.xpReward} XP treat) · $banked XP ready to feed',
        ),
        action: SnackBarAction(
          label: 'UNDO',
          onPressed: () =>
              ref.read(habitsProvider.notifier).toggleHabit(habit.id),
        ),
      ),
    );
  }

  void _animateRing(double fromCombined, double toCombined) {
    setState(() {
      _ringFrom = fromCombined.clamp(0.0, 999.0);
      _ringTo = toCombined.clamp(0.0, 999.0);
      _ringTweenKey++;
    });
  }

  Future<void> _feedPet() async {
    final pet = ref.read(petProvider);
    if (pet.availableFoodXp <= 0 || _feeding) return;
    final amount = pet.availableFoodXp; // feed all stored XP at once
    _lastYumXp = amount;
    final before = pet.level + pet.progressToNextLevel;
    setState(() => _feeding = true);
    FeedbackService.feedPet();
    _feedCtrl.forward(from: 0);
    _yumCtrl.forward(from: 0);
    _burstCtrl.forward(from: 0);
    final event = ref
        .read(petProvider.notifier)
        .feedPet(amount, commitImmediately: true);
    final afterPet = ref.read(petProvider);
    _animateRing(before, afterPet.level + afterPet.progressToNextLevel);
    if ((event != null && event.newLevel > event.oldLevel) ||
        afterPet.level > pet.level) {
      _evolveCtrl.forward(from: 0);
    }
    await Future.delayed(const Duration(milliseconds: 700));
    if (mounted) setState(() => _feeding = false);
  }

  Future<void> _closeTutorial({bool markSeen = true}) async {
    if (markSeen) {
      await ref.read(storageServiceProvider).saveHomeTutorialSeen(true);
    }
    if (mounted) setState(() => _showTutorial = false);
  }

  void _openHabitActions(Habit habit) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
    showModalBottomSheet(
      context: context,
      backgroundColor: surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: habit.category.color.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(habit.iconData, color: habit.category.color),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          habit.title,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: textPrimary,
                          ),
                        ),
                        Text(
                          '${habit.category.name} · ${habit.routinePlacement.label} · +${habit.xpReward} XP',
                          style: TextStyle(fontSize: 12, color: textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 50,
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.push(
                      context,
                      AppPageRoute(page: CreateHabitPage(habitToEdit: habit)),
                    );
                  },
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit habit'),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 50,
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    ref
                        .read(habitsProvider.notifier)
                        .toggleArchiveHabit(habit.id);
                    Navigator.pop(ctx);
                  },
                  style: OutlinedButton.styleFrom(
                    backgroundColor: isDark
                        ? const Color(0xFF151F1A)
                        : const Color(0xFFEFECE4),
                  ),
                  icon: const Icon(Icons.archive_outlined),
                  label: const Text('Archive habit'),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 50,
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    ref.read(habitsProvider.notifier).deleteHabit(habit.id);
                    Navigator.pop(ctx);
                  },
                  style: OutlinedButton.styleFrom(
                    backgroundColor: isDark
                        ? const Color(0xFF2C1A1B)
                        : const Color(0xFFF8E8E8),
                    side: const BorderSide(color: Color(0xFF6E2B2B)),
                    foregroundColor: GameTheme.accentRuby,
                  ),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Delete habit'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pet = ref.watch(petProvider);
    final habits = ref
        .watch(habitsProvider)
        .where((h) => !h.isArchived)
        .toList();
    final dailyHabits = habits
        .where((h) => h.frequency == HabitFrequency.daily)
        .toList();
    final completedToday = dailyHabits.where((h) => h.isCompletedToday).length;
    final total = dailyHabits.length;
    final streak = habits.fold<int>(
      0,
      (p, h) => h.currentStreak > p ? h.currentStreak : p,
    );
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark
        ? GameTheme.darkTextPrimary
        : GameTheme.lightTextPrimary;
    final textSecondary = isDark
        ? GameTheme.darkTextSecondary
        : GameTheme.lightTextSecondary;
    final surface = isDark
        ? GameTheme.darkSurfaceCard
        : GameTheme.lightSurfaceCard;
    final border = isDark
        ? GameTheme.darkSurfaceBorder
        : GameTheme.lightSurfaceBorder;
    final scaffold = isDark
        ? GameTheme.darkBackground
        : GameTheme.lightBackground;

    // keep ring target in sync with pet when not animating a specific event
    if (_ringTweenKey == 0) {
      _ringFrom = pet.level + pet.progressToNextLevel;
      _ringTo = _ringFrom;
    }

    String petQuote;
    if (_yumCtrl.isAnimating || _feeding) {
      petQuote = '"Warm and content."';
    } else if (pet.availableFoodXp > 0) {
      petQuote = '"${pet.availableFoodXp} XP in treats. Feed me to grow."';
    } else {
      petQuote = '"Complete a habit to earn treats."';
    }

    final active = dailyHabits.where((h) => !h.isCompletedToday).toList();
    final done = dailyHabits.where((h) => h.isCompletedToday).toList();

    List<Widget> buildGroup(RoutinePlacement placement, List<Habit> items) {
      final group = items
          .where((h) => h.routinePlacement == placement)
          .toList();
      if (group.isEmpty) return [];
      final doneCount = group.where((h) => h.isCompletedToday).length;
      return [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
          child: Row(
            children: [
              Icon(placement.icon, size: 16, color: textSecondary),
              const SizedBox(width: 6),
              Text(
                placement.label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                ),
              ),
              const Spacer(),
              Text(
                '$doneCount/${group.length}',
                style: TextStyle(
                  fontSize: 12,
                  color: textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        ...group.map(
          (h) => _HabitCardRow(
            habit: h,
            isDark: isDark,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
            surface: surface,
            border: border,
            onTap: () => _openHabitActions(h),
            onToggle: () => _completeHabit(h),
          ),
        ),
      ];
    }

    final mainChildren = <Widget>[
      _habitatCard(
        pet,
        isDark,
        textPrimary,
        textSecondary,
        surface,
        border,
        petQuote,
      ),
      const SizedBox(height: 12),
      _dailyProgressCard(
        completedToday,
        total,
        isDark,
        textPrimary,
        textSecondary,
        surface,
        border,
      ),
      const SizedBox(height: 4),
      ...RoutinePlacement.values.expand((p) => buildGroup(p, active)),
      if (done.isNotEmpty) ...[
        const SizedBox(height: 8),
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => setState(() => _showCompleted = !_showCompleted),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
            child: Row(
              children: [
                Icon(
                  _showCompleted ? Icons.expand_less : Icons.expand_more,
                  color: textSecondary,
                ),
                const SizedBox(width: 4),
                Text(
                  'Done today (${done.length})',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_showCompleted)
          ...done.map(
            (h) => Opacity(
              opacity: 0.72,
              child: _HabitCardRow(
                habit: h,
                isDark: isDark,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                surface: surface,
                border: border,
                completedStyle: true,
                onTap: () => _openHabitActions(h),
                onToggle: () => _completeHabit(h),
              ),
            ),
          ),
      ],
      if (dailyHabits.isEmpty)
        Container(
          margin: const EdgeInsets.only(top: 20),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: border),
          ),
          child: Column(
            children: [
              Text(
                total == 0 && habits.isEmpty
                    ? 'Nothing here yet'
                    : 'No daily habits today',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Add a few small habits to get started.',
                textAlign: TextAlign.center,
                style: TextStyle(color: textSecondary),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).removeCurrentSnackBar();
                  Navigator.push(
                    context,
                    AppPageRoute(page: const CreateHabitPage()),
                  );
                },
                icon: const Icon(Icons.add),
                label: const Text('Add a habit'),
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: widget.onNavigateToHabits,
                child: const Text('Open Routines'),
              ),
            ],
          ),
        ),
    ];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            CustomScrollView(
              slivers: [
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _TopBarDelegate(
                    minExtentHeight: 48,
                    maxExtentHeight: 48,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                      decoration: BoxDecoration(
                        color: scaffold,
                        border: Border(
                          bottom: BorderSide(
                            color: border.withValues(alpha: 0.4),
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              DateFormat('EEEE, MMM d').format(DateTime.now()),
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: textSecondary,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? GameTheme.accentGoldTint
                                  : const Color(0xFFF4E8D2),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.local_fire_department_rounded,
                                  size: 14,
                                  color: GameTheme.accentGold,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '$streak',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: GameTheme.accentGold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate(mainChildren),
                  ),
                ),
              ],
            ),
            if (_showTutorial) _buildTutorialOverlay(isDark),
          ],
        ),
      ),
    );
  }

  Rect? _rectForKey(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx == null) return null;
    final box = ctx.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    final offset = box.localToGlobal(Offset.zero);
    return offset & box.size;
  }

  Widget _buildTutorialOverlay(bool isDark) {
    final mq = MediaQuery.of(context);
    final size = mq.size;
    final steps = const [
      _TutStep(
        'Your companion',
        'Finish habits to earn treats and help them grow.',
      ),
      _TutStep(
        'Check things off',
        'Tap the circle to finish a habit, or tap the card to edit it.',
      ),
      _TutStep(
        'Feed to grow',
        'Treats you earn show up here. Tap Feed to give them all at once.',
      ),
      _TutStep(
        'Look around',
        'Pet Garden shows growth stages. Routines keeps your calendar and streaks.',
      ),
    ];
    final step = steps[_tutorialStep.clamp(0, steps.length - 1)];
    Rect? target;
    if (_tutorialStep == 0) target = _rectForKey(_habitatKey);
    if (_tutorialStep == 2) target = _rectForKey(_feedKey);
    if (_tutorialStep == 3) target = _rectForKey(_gardenKey);
    if (_tutorialStep == 1) {
      target = Rect.fromLTWH(16, size.height * 0.48, size.width - 32, 120);
    }
    target ??= Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.42),
      width: size.width - 40,
      height: 180,
    );
    final spotlight = target.inflate(8);

    final cardBg = isDark ? const Color(0xFF1B2821) : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xFF1A1C1E);
    final textSecondary = isDark
        ? const Color(0xFFB7C4BB)
        : const Color(0xFF5C665F);
    final tooltipTop = spotlight.bottom + 16 < size.height - 220
        ? spotlight.bottom + 16
        : (spotlight.top - 220).clamp(80.0, size.height - 240);

    return Positioned.fill(
      child: Material(
        type: MaterialType.transparency,
        child: Stack(
          children: [
            // dim with spotlight cutout
            Positioned.fill(
              child: GestureDetector(
                onTap: () {},
                behavior: HitTestBehavior.opaque,
                child: CustomPaint(painter: _SpotlightPainter(rect: spotlight)),
              ),
            ),
            // glowing border
            Positioned.fromRect(
              rect: spotlight,
              child: IgnorePointer(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: const Color(0xFF58B37C),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF58B37C).withValues(alpha: 0.35),
                        blurRadius: 24,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              top: tooltipTop,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFF25352C)
                        : const Color(0xFFE2DFD7),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Step ${_tutorialStep + 1} of ${steps.length}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF58B37C),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      step.title,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      step.body,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.4,
                        color: textSecondary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        TextButton(
                          onPressed: () => _closeTutorial(),
                          child: const Text('Skip'),
                        ),
                        const Spacer(),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(0, 44),
                            padding: const EdgeInsets.symmetric(horizontal: 18),
                          ),
                          onPressed: () {
                            if (_tutorialStep < steps.length - 1) {
                              setState(() => _tutorialStep++);
                            } else {
                              _closeTutorial();
                            }
                          },
                          child: Text(
                            _tutorialStep < steps.length - 1
                                ? 'Next'
                                : 'Got it',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _habitatCard(
    Pet pet,
    bool isDark,
    Color textPrimary,
    Color textSecondary,
    Color surface,
    Color border,
    String petQuote,
  ) {
    final canFeed = pet.availableFoodXp > 0;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF1E3528)
                      : const Color(0xFFDDE7E0),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Sunlit meadow',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? GameTheme.accentMintText
                        : GameTheme.lightPrimary,
                  ),
                ),
              ),
              const Spacer(),
              InkWell(
                key: _gardenKey,
                borderRadius: BorderRadius.circular(20),
                onTap: () {
                  ScaffoldMessenger.of(context).removeCurrentSnackBar();
                  Navigator.of(context).push(
                    PageRouteBuilder(
                      transitionDuration: const Duration(milliseconds: 420),
                      reverseTransitionDuration: const Duration(
                        milliseconds: 320,
                      ),
                      pageBuilder: (_, __, ___) => const PetSanctuaryScreen(),
                      transitionsBuilder: (_, anim, secondary, child) {
                        final curved = CurvedAnimation(
                          parent: anim,
                          curve: Curves.easeOutCubic,
                          reverseCurve: Curves.easeInCubic,
                        );
                        return FadeTransition(
                          opacity: curved,
                          child: ScaleTransition(
                            scale: Tween<double>(
                              begin: 0.92,
                              end: 1.0,
                            ).animate(curved),
                            child: child,
                          ),
                        );
                      },
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: Text(
                    'Pet Garden →',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: textSecondary,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: 220,
            height: 220,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                AnimatedBuilder(
                  animation: Listenable.merge([
                    _idleCtrl,
                    _wiggleCtrl,
                    _feedCtrl,
                    _evolveCtrl,
                  ]),
                  builder: (_, __) {
                    final breathe =
                        1.0 +
                        (Curves.easeInOut.transform(_idleCtrl.value) * 0.025);
                    final bob = math.sin(_idleCtrl.value * math.pi) * 3.0;
                    final wiggle =
                        math.sin(_wiggleCtrl.value * math.pi * 4) *
                        (1 - _wiggleCtrl.value) *
                        0.06;
                    // feed: 0–150ms squash, 150–400ms launch up + stretch + wiggle, 400–700ms elastic settle
                    double feedScaleY = 1.0;
                    double feedScaleX = 1.0;
                    double feedDy = 0.0;
                    double feedRot = wiggle;
                    final t = _feedCtrl.value;
                    if (t > 0 && t < 1) {
                      final ms = t * 700.0;
                      if (ms < 150) {
                        final p = Curves.easeOut.transform(ms / 150.0);
                        feedScaleY = 1.0 - 0.12 * p;
                        feedScaleX = 1.0 + 0.08 * p;
                      } else if (ms < 400) {
                        final p = (ms - 150.0) / 250.0;
                        final pe = Curves.easeOut.transform(p);
                        feedScaleY = 0.88 + 0.22 * pe;
                        feedScaleX = 1.08 - 0.14 * pe;
                        feedDy = -18.0 * math.sin(pe * math.pi);
                        feedRot =
                            wiggle + math.sin(p * math.pi * 3) * 0.14 * (1 - p);
                      } else {
                        final p = (ms - 400.0) / 300.0;
                        final e = Curves.elasticOut.transform(p);
                        feedScaleY = 0.9 + 0.1 * e;
                        feedScaleX = 1.06 - 0.06 * e;
                        feedDy = 0.0;
                        feedRot = wiggle * p;
                      }
                    }
                    final evolve =
                        1.0 + math.sin(_evolveCtrl.value * math.pi) * 0.08;
                    return Transform.translate(
                      offset: Offset(0, -bob + feedDy),
                      child: Transform.rotate(
                        angle: feedRot,
                        child: Transform.scale(
                          scaleX: breathe * feedScaleX * evolve,
                          scaleY: breathe * feedScaleY * evolve,
                          child: PetCanvas(
                            pet: pet,
                            size: 200,
                            isFeeding: _feeding,
                          ),
                        ),
                      ),
                    );
                  },
                ),
                // smooth progress badge
                Positioned(
                  bottom: 8,
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey(_ringTweenKey),
                    tween: Tween(begin: _ringFrom, end: _ringTo),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, __) {
                      final pct = ((v - v.floor()) * 100).round().clamp(0, 100);
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? GameTheme.darkBackground
                              : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: border),
                        ),
                        child: Text(
                          '$pct%',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: textPrimary,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                // yum pill
                AnimatedBuilder(
                  animation: _yumCtrl,
                  builder: (_, __) {
                    if (_yumCtrl.value == 0 || _yumCtrl.value == 1)
                      return const SizedBox.shrink();
                    final t = _yumCtrl.value;
                    final opacity = t < 0.2
                        ? (t / 0.2)
                        : (t > 0.65 ? (1 - (t - 0.65) / 0.35) : 1.0);
                    final dy = -28.0 * Curves.easeOut.transform(t);
                    return Positioned(
                      top: 26 + dy,
                      child: Opacity(
                        opacity: opacity.clamp(0.0, 1.0),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF58B37C)
                                : const Color(0xFF1B4332),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'Yum! +$_lastYumXp XP',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
                // particle burst
                AnimatedBuilder(
                  animation: _burstCtrl,
                  builder: (_, __) {
                    if (_burstCtrl.value == 0 || _burstCtrl.value == 1)
                      return const SizedBox.shrink();
                    return CustomPaint(
                      size: const Size(220, 220),
                      painter: _BurstPainter(progress: _burstCtrl.value),
                    );
                  },
                ),
                // evolution ring pulse
                AnimatedBuilder(
                  animation: _evolveCtrl,
                  builder: (_, __) {
                    if (_evolveCtrl.value == 0 || _evolveCtrl.value == 1)
                      return const SizedBox.shrink();
                    final t = _evolveCtrl.value;
                    final r = 70.0 + 50.0 * Curves.easeOut.transform(t);
                    return Container(
                      width: r * 2,
                      height: r * 2,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFF58B37C)
                              .withValues(alpha: (1 - t) * 0.7),
                          width: 3,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${pet.name} · Level ${pet.level}',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${pet.petStage.title} · ${pet.currentXp} / ${pet.requiredXpForNextLevel} XP',
            style: TextStyle(fontSize: 13, color: textSecondary),
          ),
          const SizedBox(height: 6),
          Text(
            petQuote,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontStyle: FontStyle.italic,
              color: textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            key: _feedKey,
            height: 54,
            width: double.infinity,
            child: ElevatedButton(
              onPressed: canFeed ? _feedPet : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: canFeed
                    ? (isDark ? GameTheme.primary : GameTheme.lightPrimary)
                    : (isDark
                          ? const Color(0xFF25302B)
                          : const Color(0xFFE5E7E2)),
                foregroundColor: canFeed
                    ? (isDark ? const Color(0xFF0E1511) : Colors.white)
                    : textSecondary,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    canFeed
                        ? Icons.restaurant_rounded
                        : Icons.no_meals_outlined,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    canFeed
                        ? 'Feed ${pet.name} (+${pet.availableFoodXp} XP)'
                        : 'No treats yet',
                  ),
                  if (canFeed) ...[
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'READY',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dailyProgressCard(
    int done,
    int total,
    bool isDark,
    Color textPrimary,
    Color textSecondary,
    Color surface,
    Color border,
  ) {
    final remaining = (total - done).clamp(0, 999);
    final earned = done * 30;
    final progress = total <= 0 ? 0.0 : (done / total).clamp(0.0, 1.0);
    final accent = isDark ? GameTheme.primary : GameTheme.lightPrimary;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Daily progress',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: textPrimary,
                ),
              ),
              const Spacer(),
              Text(
                '$done of $total',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: progress),
              duration: const Duration(milliseconds: 450),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => LinearProgressIndicator(
                value: v,
                minHeight: 10,
                backgroundColor: border,
                color: accent,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            done == 0
                ? '$remaining habits remaining'
                : '$remaining habits remaining · +$earned XP treats earned',
            style: TextStyle(fontSize: 12, color: textSecondary),
          ),
        ],
      ),
    );
  }
}

class _TopBarDelegate extends SliverPersistentHeaderDelegate {
  final double minExtentHeight;
  final double maxExtentHeight;
  final Widget child;
  _TopBarDelegate({
    required this.minExtentHeight,
    required this.maxExtentHeight,
    required this.child,
  });
  @override
  double get minExtent => minExtentHeight;
  @override
  double get maxExtent => maxExtentHeight;
  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => SizedBox.expand(child: child);
  @override
  bool shouldRebuild(covariant _TopBarDelegate oldDelegate) =>
      oldDelegate.child != child ||
      oldDelegate.maxExtentHeight != maxExtentHeight ||
      oldDelegate.minExtentHeight != minExtentHeight;
}

class _HabitCardRow extends StatefulWidget {
  final Habit habit;
  final bool isDark;
  final Color textPrimary;
  final Color textSecondary;
  final Color surface;
  final Color border;
  final bool completedStyle;
  final VoidCallback onTap;
  final VoidCallback onToggle;
  const _HabitCardRow({
    required this.habit,
    required this.isDark,
    required this.textPrimary,
    required this.textSecondary,
    required this.surface,
    required this.border,
    this.completedStyle = false,
    required this.onTap,
    required this.onToggle,
  });

  @override
  State<_HabitCardRow> createState() => _HabitCardRowState();
}

class _HabitCardRowState extends State<_HabitCardRow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  bool _showXp = false;
  bool _pendingComplete = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _handleToggle() async {
    final wasDone = widget.habit.isCompletedToday || _pendingComplete;
    if (!wasDone) {
      if (_pendingComplete) return;
      setState(() => _pendingComplete = true);
      _ctrl.forward(from: 0);
      setState(() => _showXp = true);
      await Future.delayed(const Duration(milliseconds: 420));
      if (!mounted) return;
      widget.onToggle(); // commit -> moves to completed
      if (mounted)
        setState(() {
          _pendingComplete = false;
          _showXp = false;
        });
    } else {
      widget.onToggle();
    }
  }

  @override
  Widget build(BuildContext context) {
    final h = widget.habit;
    final done = h.isCompletedToday || _pendingComplete;
    final iconBg = h.category.color.withValues(
      alpha: widget.isDark ? 0.18 : 0.14,
    );
    final accent = widget.isDark ? GameTheme.primary : GameTheme.lightPrimary;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 220),
      opacity: _pendingComplete ? 0.72 : 1.0,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: widget.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: widget.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: widget.onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(h.iconData, color: h.category.color, size: 22),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        h.title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: done || widget.completedStyle
                              ? widget.textSecondary
                              : widget.textPrimary,
                          decoration: done ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${h.category.name} · ${h.routinePlacement.label}',
                        style: TextStyle(
                          fontSize: 12,
                          color: widget.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: widget.isDark
                        ? const Color(0xFF1E3528)
                        : const Color(0xFFDDE7E0),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '+${h.xpReward} XP',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: widget.isDark
                          ? const Color(0xFF6FD095)
                          : GameTheme.lightPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 36,
                  height: 40,
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      if (_showXp)
                        AnimatedBuilder(
                          animation: _ctrl,
                          builder: (_, __) {
                            final t = _ctrl.value;
                            return Positioned(
                              top: -8 - 18 * Curves.easeOut.transform(t),
                              child: Opacity(
                                opacity: (1 - t).clamp(0.0, 1.0),
                                child: Text(
                                  '+${h.xpReward} XP',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: accent,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      GestureDetector(
                        onTap: _handleToggle,
                        child: AnimatedBuilder(
                          animation: _ctrl,
                          builder: (_, child) {
                            final t = _ctrl.value;
                            final scale = t == 0
                                ? 1.0
                                : (t < 0.5
                                      ? 1.0 + 0.25 * (t / 0.5)
                                      : 1.25 - 0.25 * ((t - 0.5) / 0.5));
                            return Transform.scale(scale: scale, child: child);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: done ? accent : Colors.transparent,
                              border: Border.all(
                                color: done ? accent : const Color(0xFF3A4D42),
                                width: 1.5,
                              ),
                            ),
                            child: done
                                ? Icon(
                                    Icons.check,
                                    size: 16,
                                    color: widget.isDark
                                        ? const Color(0xFF0E1511)
                                        : Colors.white,
                                  )
                                : null,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BurstPainter extends CustomPainter {
  final double progress;
  _BurstPainter({required this.progress});
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final rnd = math.Random(4);
    final colors = [
      const Color(0xFFFF7AA2),
      const Color(0xFF58B37C),
      const Color(0xFFFFE08A),
      const Color(0xFF8BE0C0),
    ];
    final count = 8;
    for (int i = 0; i < count; i++) {
      final angle = (i / count) * math.pi * 2;
      final dist = 20 + 55 * Curves.easeOut.transform(progress);
      final p = Offset(
        c.dx + math.cos(angle) * dist,
        c.dy + math.sin(angle) * dist - 10,
      );
      final alpha = (1 - progress).clamp(0.0, 1.0);
      final col = colors[i % colors.length].withValues(alpha: alpha);
      if (i.isEven) {
        // heart-ish dot
        canvas.drawCircle(p, 4.2 * (1 - progress * 0.3), Paint()..color = col);
      } else {
        final sp = Paint()
          ..color = col
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(p.translate(-4, 0), p.translate(4, 0), sp);
        canvas.drawLine(p.translate(0, -4), p.translate(0, 4), sp);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BurstPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _TutStep {
  final String title;
  final String body;
  const _TutStep(this.title, this.body);
}

class _SpotlightPainter extends CustomPainter {
  final Rect rect;
  _SpotlightPainter({required this.rect});
  @override
  void paint(Canvas canvas, Size size) {
    final overlay = Path()..addRect(Offset.zero & size);
    final hole = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(18)));
    final path = Path.combine(PathOperation.difference, overlay, hole);
    canvas.drawPath(
      path,
      Paint()..color = Colors.black.withValues(alpha: 0.72),
    );
  }

  @override
  bool shouldRepaint(covariant _SpotlightPainter oldDelegate) =>
      oldDelegate.rect != rect;
}
