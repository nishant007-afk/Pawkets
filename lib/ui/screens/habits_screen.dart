import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../models/habit.dart';
import '../../core/theme/game_theme.dart';
import '../../providers/app_providers.dart';
import '../../services/feedback_service.dart';
import '../widgets/habit_card.dart';
import '../widgets/habit_quick_action_sheet.dart';
import '../widgets/habit_toggle_toast.dart';
import '../widgets/shimmer_skeleton.dart';
import 'create_habit_page.dart';

class HabitsScreen extends ConsumerStatefulWidget {
  const HabitsScreen({super.key});

  @override
  ConsumerState<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends ConsumerState<HabitsScreen> {
  bool _isLoading = true;
  HabitFrequency _selectedFrequency = HabitFrequency.daily;
  CategoryItem? _selectedCategory;
  bool _showArchived = false;
  bool _isSearchOpen = false;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    });
  }

  void _navigateToCreateHabit() {
    FeedbackService.lightTap();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CreateHabitPage(initialFrequency: _selectedFrequency),
      ),
    );
  }

  void _handleHabitToggle(Habit habit) {
    FeedbackService.habitCompleted();
    final result = ref.read(habitsProvider.notifier).toggleHabit(habit.id);
    HabitToggleFeedback.afterToggle(
      context,
      ref,
      habitId: habit.id,
      result: result,
    );
  }

  void _handleQuickAction(Habit habit) {
    HabitQuickActionSheet.show(context, habit);
  }

  @override
  Widget build(BuildContext context) {
    final allHabits = ref.watch(habitsProvider);
    final allCategories = ref.watch(categoriesProvider);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark
        ? GameTheme.darkTextPrimary
        : GameTheme.lightTextPrimary;
    final textSecondary = isDark
        ? GameTheme.darkTextSecondary
        : GameTheme.lightTextSecondary;
    final textMuted = isDark
        ? GameTheme.darkTextMuted
        : GameTheme.lightTextMuted;
    final surfaceCard = isDark ? GameTheme.darkSurfaceCard : GameTheme.surface;
    final surfaceRaised = isDark
        ? GameTheme.darkSurfaceElevated
        : GameTheme.surfaceRaised;
    final borderSubtle = isDark
        ? GameTheme.darkSurfaceBorder
        : GameTheme.surfaceBorderSubtle;

    // Filter by frequency
    final freqHabits = allHabits
        .where((h) => h.frequency == _selectedFrequency)
        .toList();

    // Filter by category
    final categoryFiltered = _selectedCategory == null
        ? freqHabits
        : freqHabits
              .where((h) => h.category.id == _selectedCategory!.id)
              .toList();

    // Filter by search query
    final searchFiltered = _searchQuery.trim().isEmpty
        ? categoryFiltered
        : categoryFiltered
              .where(
                (h) => h.title.toLowerCase().contains(
                  _searchQuery.trim().toLowerCase(),
                ),
              )
              .toList();

    final activeHabits = searchFiltered.where((h) => !h.isArchived).toList();
    final archivedHabits = searchFiltered.where((h) => h.isArchived).toList();

    final morningHabits = activeHabits
        .where((h) => h.timeOfDay == HabitTimeOfDay.morning)
        .toList();
    final afternoonHabits = activeHabits
        .where((h) => h.timeOfDay == HabitTimeOfDay.afternoon)
        .toList();
    final eveningHabits = activeHabits
        .where((h) => h.timeOfDay == HabitTimeOfDay.evening)
        .toList();
    final anytimeHabits = activeHabits
        .where((h) => h.timeOfDay == HabitTimeOfDay.anytime)
        .toList();

    final completedTodayCount = activeHabits
        .where((h) => h.isCompletedToday)
        .length;

    return Scaffold(
      floatingActionButton: Semantics(
        label: 'Add new habit',
        button: true,
        child: FloatingActionButton.extended(
          onPressed: _navigateToCreateHabit,
          backgroundColor: GameTheme.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          icon: const Icon(Icons.add_rounded, size: 20),
          label: const Text(
            'New Habit',
            style: TextStyle(
              fontFamily: GameTextStyles.bodyFamily,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: GameMotion.slow,
          child: _isLoading
              ? const HabitsSkeleton(key: ValueKey('habits-skeleton'))
              : SingleChildScrollView(
                  key: const ValueKey('habits-content'),
                  physics: const ClampingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Header Title & Actions ─────────────────────────────
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Habits",
                                style: TextStyle(
                                  fontFamily: GameTextStyles.displayFamily,
                                  fontSize: 26,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.5,
                                  color: textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$completedTodayCount of ${activeHabits.length} habits completed today',
                                style: TextStyle(
                                  fontFamily: GameTextStyles.bodyFamily,
                                  fontSize: 12.5,
                                  color: textSecondary,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              Semantics(
                                label: _isSearchOpen
                                    ? 'Close search'
                                    : 'Search habits',
                                button: true,
                                child: IconButton(
                                  icon: Icon(
                                    _isSearchOpen
                                        ? Icons.search_off_rounded
                                        : Icons.search_rounded,
                                    color: _isSearchOpen
                                        ? GameTheme.primary
                                        : textSecondary,
                                    size: 22,
                                  ),
                                  tooltip: 'Search Habits',
                                  onPressed: () {
                                    setState(() {
                                      _isSearchOpen = !_isSearchOpen;
                                      if (!_isSearchOpen) _searchQuery = '';
                                    });
                                  },
                                ),
                              ),
                              Semantics(
                                label: _showArchived
                                    ? 'Hide archived habits'
                                    : 'Show archived habits',
                                button: true,
                                child: IconButton(
                                  icon: Icon(
                                    _showArchived
                                        ? Icons.inventory_2_rounded
                                        : Icons.inventory_2_outlined,
                                    color: _showArchived
                                        ? GameTheme.primary
                                        : textSecondary,
                                    size: 22,
                                  ),
                                  tooltip: 'Archived Habits',
                                  onPressed: () => setState(
                                    () => _showArchived = !_showArchived,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),

                      // ── Collapsible Search Bar ─────────────────────────────
                      AnimatedSize(
                        duration: GameMotion.base,
                        curve: Curves.easeInOut,
                        child: _isSearchOpen
                            ? Padding(
                                padding: const EdgeInsets.only(
                                  top: 12,
                                  bottom: 4,
                                ),
                                child: TextField(
                                  autofocus: true,
                                  style: TextStyle(
                                    fontFamily: GameTextStyles.bodyFamily,
                                    fontSize: 13,
                                    color: textPrimary,
                                  ),
                                  decoration: InputDecoration(
                                    hintText: 'Search routines & tasks...',
                                    hintStyle: TextStyle(
                                      fontFamily: GameTextStyles.bodyFamily,
                                      fontSize: 13,
                                      color: textMuted,
                                    ),
                                    prefixIcon: Icon(
                                      Icons.search_rounded,
                                      size: 18,
                                      color: textMuted,
                                    ),
                                    filled: true,
                                    fillColor: surfaceCard,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 10,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(
                                        GameRadius.lg,
                                      ),
                                      borderSide: BorderSide(
                                        color: borderSubtle,
                                      ),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(
                                        GameRadius.lg,
                                      ),
                                      borderSide: BorderSide(
                                        color: borderSubtle,
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(
                                        GameRadius.lg,
                                      ),
                                      borderSide: const BorderSide(
                                        color: GameTheme.primary,
                                        width: 1.5,
                                      ),
                                    ),
                                  ),
                                  onChanged: (val) =>
                                      setState(() => _searchQuery = val),
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),

                      const SizedBox(height: 18),

                      // ── 7-Day Matrix Weekly Strip ─────────────────────────
                      _buildRollingWeekStrip(
                        isDark,
                        surfaceCard,
                        borderSubtle,
                        textPrimary,
                        textSecondary,
                      ),

                      const SizedBox(height: 18),

                      // ── Frequency Tabs (Daily, Weekly, Monthly) ────────────
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: surfaceRaised,
                          borderRadius: BorderRadius.circular(GameRadius.lg),
                        ),
                        child: Row(
                          children: HabitFrequency.values.map((freq) {
                            final isSelected = _selectedFrequency == freq;
                            return Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  FeedbackService.lightTap();
                                  setState(() => _selectedFrequency = freq);
                                },
                                child: AnimatedContainer(
                                  duration: GameMotion.quick,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? surfaceCard
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(9),
                                    boxShadow: null,
                                  ),
                                  child: Text(
                                    freq.displayName,
                                    style: TextStyle(
                                      fontFamily: GameTextStyles.bodyFamily,
                                      fontSize: 12.5,
                                      fontWeight: isSelected
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                      color: isSelected
                                          ? GameTheme.primary
                                          : textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),

                      const SizedBox(height: 14),

                      // ── Category Filter Chips ─────────────────────────────
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        child: Row(
                          children: [
                            _buildCategoryChip(
                              label: 'All Habits',
                              isSelected: _selectedCategory == null,
                              isDark: isDark,
                              onTap: () =>
                                  setState(() => _selectedCategory = null),
                            ),
                            const SizedBox(width: 8),
                            for (final cat in allCategories) ...[
                              const SizedBox(width: 8),
                              _buildCategoryChip(
                                label: cat.name,
                                dotColor: cat.color,
                                isSelected: _selectedCategory?.id == cat.id,
                                isDark: isDark,
                                onTap: () =>
                                    setState(() => _selectedCategory = cat),
                              ),
                            ],
                          ],
                        ),
                      ),

                      const SizedBox(height: 22),

                      // ── Habits Routine Stacks ──────────────────────────────
                      if (_showArchived) ...[
                        _buildSectionHeader(
                          'ARCHIVED HABITS (${archivedHabits.length})',
                          textMuted,
                        ),
                        const SizedBox(height: 12),
                        if (archivedHabits.isEmpty)
                          _buildEmptyState(
                            'No archived habits.',
                            textMuted,
                            isDark,
                          )
                        else
                          for (final h in archivedHabits) ...[
                            _buildHabitItem(h),
                            const SizedBox(height: 10),
                          ],
                      ] else if (activeHabits.isEmpty) ...[
                        _buildEmptyState(
                          _searchQuery.isNotEmpty
                              ? 'No habits match "$_searchQuery".'
                              : 'No habits here yet. Tap + to create one.',
                          textMuted,
                          isDark,
                        ),
                      ] else ...[
                        if (_selectedFrequency == HabitFrequency.daily) ...[
                          if (morningHabits.isNotEmpty) ...[
                            _buildRoutineGroup(
                              'Morning Routine',
                              morningHabits,
                              textPrimary,
                              textMuted,
                            ),
                            const SizedBox(height: 20),
                          ],
                          if (afternoonHabits.isNotEmpty) ...[
                            _buildRoutineGroup(
                              'Midday Focus',
                              afternoonHabits,
                              textPrimary,
                              textMuted,
                            ),
                            const SizedBox(height: 20),
                          ],
                          if (eveningHabits.isNotEmpty) ...[
                            _buildRoutineGroup(
                              'Evening Reflection',
                              eveningHabits,
                              textPrimary,
                              textMuted,
                            ),
                            const SizedBox(height: 20),
                          ],
                          if (anytimeHabits.isNotEmpty) ...[
                            _buildRoutineGroup(
                              'Anytime Tasks',
                              anytimeHabits,
                              textPrimary,
                              textMuted,
                            ),
                            const SizedBox(height: 20),
                          ],
                        ] else ...[
                          for (final h in activeHabits) ...[
                            _buildHabitItem(h),
                            const SizedBox(height: 10),
                          ],
                        ],

                        ],

                      const SizedBox(height: 70), // Bottom clearance for FAB
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildHabitItem(Habit h) {
    return Dismissible(
      key: ValueKey('habit_${h.id}'),
      direction: DismissDirection.horizontal,
      background: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 20),
        decoration: BoxDecoration(
          color: GameTheme.primary.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(GameRadius.lg),
        ),
        child: const Row(
          children: [
            Icon(
              Icons.check_circle_rounded,
              color: GameTheme.primary,
              size: 22,
            ),
            SizedBox(width: 8),
            Text(
              'Complete',
              style: TextStyle(
                fontFamily: GameTextStyles.bodyFamily,
                fontWeight: FontWeight.w700,
                color: GameTheme.primary,
              ),
            ),
          ],
        ),
      ),
      secondaryBackground: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: GameTheme.accentGold.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(GameRadius.lg),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              'Options',
              style: TextStyle(
                fontFamily: GameTextStyles.bodyFamily,
                fontWeight: FontWeight.w700,
                color: GameTheme.accentGold,
              ),
            ),
            SizedBox(width: 8),
            Icon(
              Icons.more_horiz_rounded,
              color: GameTheme.accentGold,
              size: 22,
            ),
          ],
        ),
      ),
      onUpdate: (details) {
        if (details.reached && !details.previousReached) {
          FeedbackService.lightTap();
        }
      },
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          _handleHabitToggle(h);
          return false;
        } else {
          _handleQuickAction(h);
          return false;
        }
      },
      child: Semantics(
        label:
            '${h.title}${h.isCompletedToday ? ', completed' : ''}, ${h.currentStreak} day streak',
        button: true,
        child: GestureDetector(
          onLongPress: () => _handleQuickAction(h),
          child: HabitCard(habit: h, onToggle: () => _handleHabitToggle(h)),
        ),
      ),
    );
  }

  Widget _buildRoutineGroup(
    String title,
    List<Habit> habits,
    Color textPrimary,
    Color textMuted,
  ) {
    final completedCount = habits.where((h) => h.isCompletedToday).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: TextStyle(
                fontFamily: GameTextStyles.bodyFamily,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
                color: textPrimary,
              ),
            ),
            Text(
              '$completedCount/${habits.length}',
              style: TextStyle(
                fontFamily: GameTextStyles.monoFamily,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (final h in habits) ...[
          _buildHabitItem(h),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildRollingWeekStrip(
    bool isDark,
    Color surfaceCard,
    Color borderSubtle,
    Color textPrimary,
    Color textSecondary,
  ) {
    final now = DateTime.now();
    final days = List.generate(7, (i) => now.subtract(Duration(days: 6 - i)));

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: days.map((date) {
          final isToday =
              date.year == now.year &&
              date.month == now.month &&
              date.day == now.day;
          final isPast = date.isBefore(DateTime(now.year, now.month, now.day));
          final dayStr = DateFormat('E').format(date).substring(0, 1);
          final dateStr = DateFormat('d').format(date);

          return Column(
            children: [
              Text(
                dayStr,
                style: TextStyle(
                  fontFamily: GameTextStyles.bodyFamily,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: isToday ? GameTheme.primary : textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: isToday ? GameTheme.primary : Colors.transparent,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  dateStr,
                  style: TextStyle(
                    fontFamily: GameTextStyles.bodyFamily,
                    fontSize: 13,
                    fontWeight: isToday ? FontWeight.w600 : FontWeight.w400,
                    color: isToday ? Colors.white : textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Container(
                width: 4,
                height: 4,
                decoration: BoxDecoration(
                  color: (isPast || isToday)
                      ? (isToday ? GameTheme.primary : (isDark ? Colors.white38 : const Color(0xFFC0BCB0)))
                      : Colors.transparent,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildCategoryChip({
    required String label,
    Color? dotColor,
    required bool isSelected,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
        onTap: () {
          FeedbackService.lightTap();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
          color: isSelected
              ? GameTheme.primary
              : (isDark ? GameTheme.darkSurface : GameTheme.surface),
          borderRadius: BorderRadius.circular(GameRadius.md),
          border: Border.all(
            color: isSelected
                ? GameTheme.primary
                : (isDark
                      ? GameTheme.darkSurfaceBorder
                      : GameTheme.surfaceBorderSubtle),
          ),
        ),
        child: Row(
          children: [
            if (dotColor != null) ...[
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white : dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontFamily: GameTextStyles.bodyFamily,
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected
                    ? Colors.white
                    : (isDark
                          ? GameTheme.darkTextPrimary
                          : GameTheme.lightTextPrimary),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, Color textMuted) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title,
        style: TextStyle(
          fontFamily: GameTextStyles.bodyFamily,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
          color: textMuted,
        ),
      ),
    );
  }

  Widget _buildEmptyState(String msg, Color textMuted, bool isDark) {
    final surfaceCard = isDark ? GameTheme.darkSurfaceCard : GameTheme.surface;
    final textPrimary = isDark
        ? GameTheme.darkTextPrimary
        : GameTheme.lightTextPrimary;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 24),
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: surfaceCard,
        borderRadius: BorderRadius.circular(GameRadius.xl),
      ),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: GameTheme.primary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.spa_rounded,
              size: 26,
              color: GameTheme.primary,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'No Habits Yet',
            style: TextStyle(
              fontFamily: GameTextStyles.displayFamily,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            msg,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: GameTextStyles.bodyFamily,
              fontSize: 13,
              height: 1.4,
              color: textMuted,
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    CreateHabitPage(initialFrequency: _selectedFrequency),
              ),
            ),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text(
              'New Habit',
              style: TextStyle(
                fontFamily: GameTextStyles.bodyFamily,
                fontWeight: FontWeight.w700,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: GameTheme.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(GameRadius.lg),
              ),
              elevation: 0,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStreakCalendarHeatmap(List<Habit> habits, bool isDark) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final surfaceCard = isDark ? GameTheme.darkSurfaceCard : GameTheme.surface;
    final borderSubtle = isDark
        ? GameTheme.darkSurfaceBorder
        : GameTheme.surfaceBorderSubtle;
    final textPrimary = isDark
        ? GameTheme.darkTextPrimary
        : GameTheme.lightTextPrimary;
    final textSecondary = isDark
        ? GameTheme.darkTextSecondary
        : GameTheme.lightTextSecondary;
    final surfaceRaised = isDark
        ? GameTheme.darkSurfaceElevated
        : GameTheme.surfaceRaised;

    // Build 7x4 grid for last 4 weeks
    final cells = <_HeatmapCell>[];
    for (int week = 3; week >= 0; week--) {
      for (int day = 0; day < 7; day++) {
        final date = today.subtract(Duration(days: (week * 7) + (6 - day)));
        final dateKey = Habit.formatDate(date);
        final completedCount = habits
            .where((h) => h.completedDates.contains(dateKey))
            .length;
        final totalHabits = habits.length;
        final isFuture = date.isAfter(today);

        Color cellColor;
        if (isFuture) {
          cellColor = Colors.transparent;
        } else if (completedCount == 0) {
          cellColor = surfaceRaised;
        } else if (completedCount >= totalHabits) {
          cellColor = GameTheme.primary;
        } else {
          cellColor = GameTheme.primary.withValues(alpha: 0.3);
        }

        cells.add(
          _HeatmapCell(date: date, color: cellColor, isFuture: isFuture),
        );
      }
    }

    final monthLabel = DateFormat('MMMM yyyy').format(now);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surfaceCard,
        borderRadius: BorderRadius.circular(GameRadius.xl),
        border: Border.all(color: borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            monthLabel,
            style: TextStyle(
              fontFamily: GameTextStyles.displayFamily,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: ['M', 'T', 'W', 'T', 'F', 'S', 'S'].map((d) {
              return Expanded(
                child: Center(
                  child: Text(
                    d,
                    style: TextStyle(
                      fontFamily: GameTextStyles.bodyFamily,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: textSecondary,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 6),
          ...List.generate(4, (week) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: List.generate(7, (day) {
                  final cell = cells[week * 7 + day];
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: Container(
                        height: 20,
                        decoration: BoxDecoration(
                          color: cell.isFuture
                              ? Colors.transparent
                              : cell.color,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _HeatmapCell {
  final DateTime date;
  final Color color;
  final bool isFuture;

  const _HeatmapCell({
    required this.date,
    required this.color,
    required this.isFuture,
  });
}
