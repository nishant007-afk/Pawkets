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
import 'archived_habits_screen.dart';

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
  DateTime _selectedDate = DateTime.now();
  late DateTime _calendarMonth;
  bool _isCalendarExpanded = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _calendarMonth = DateTime(now.year, now.month, 1);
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
    final isToday =
        Habit.formatDate(_selectedDate) == Habit.formatDate(DateTime.now());
    final result = isToday
        ? ref.read(habitsProvider.notifier).toggleHabit(habit.id)
        : ref
            .read(habitsProvider.notifier)
            .toggleHabitForDate(habit.id, _selectedDate);
    HabitToggleFeedback.afterToggle(
      context,
      ref,
      habitId: habit.id,
      result: result,
      isToday: isToday,
      isOnRoutines: true,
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

    // Filter by frequency / schedule view
    final freqHabits = allHabits.where((h) {
      if (_selectedFrequency == HabitFrequency.daily) {
        return h.frequency == HabitFrequency.daily;
      } else if (_selectedFrequency == HabitFrequency.weekly) {
        // Habits active on a weekly cycle: weekly habits + daily habits
        return h.frequency == HabitFrequency.weekly ||
            h.frequency == HabitFrequency.daily;
      } else {
        // Monthly view: all active routine habits apply to monthly consistency
        return true;
      }
    }).toList();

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

    final selectedDateKey = Habit.formatDate(_selectedDate);
    final isSelectedToday =
        selectedDateKey == Habit.formatDate(DateTime.now());
    final completedForDateCount = activeHabits
        .where((h) => h.completedDates.contains(selectedDateKey))
        .length;

    final isKeyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;
    final hideCalendar = _isSearchOpen || isKeyboardOpen;

    return Scaffold(
      floatingActionButton: (activeHabits.isEmpty || hideCalendar)
          ? null
          : Semantics(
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
                                isSelectedToday
                                    ? '$completedForDateCount of ${activeHabits.length} habits completed today'
                                    : '$completedForDateCount of ${activeHabits.length} completed on ${DateFormat('EEE, MMM d').format(_selectedDate)}',
                                style: TextStyle(
                                  fontFamily: GameTextStyles.bodyFamily,
                                  fontSize: 12.5,
                                  color: textSecondary,
                                ),
                              ),
                              if (!isSelectedToday) ...[
                                const SizedBox(height: 6),
                                GestureDetector(
                                  onTap: () {
                                    FeedbackService.lightTap();
                                    setState(() {
                                      _selectedDate = DateTime.now();
                                      _calendarMonth = DateTime(
                                        _selectedDate.year,
                                        _selectedDate.month,
                                        1,
                                      );
                                    });
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 3.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: GameTheme.primary.withValues(
                                        alpha: 0.12,
                                      ),
                                      borderRadius: BorderRadius.circular(
                                        GameRadius.pill,
                                      ),
                                      border: Border.all(
                                        color: GameTheme.primary.withValues(
                                          alpha: 0.25,
                                        ),
                                        width: 0.8,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.today_rounded,
                                          size: 13,
                                          color: GameTheme.primary,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          'Jump to Today',
                                          style: TextStyle(
                                            fontFamily:
                                                GameTextStyles.bodyFamily,
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                            color: GameTheme.primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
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
                                label: 'Archived habits',
                                button: true,
                                child: IconButton(
                                  icon: Icon(
                                    Icons.inventory_2_outlined,
                                    color: textSecondary,
                                    size: 22,
                                  ),
                                  tooltip: 'Archived Habits',
                                  onPressed: () {
                                    FeedbackService.lightTap();
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            const ArchivedHabitsScreen(),
                                      ),
                                    );
                                  },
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

                      if (!hideCalendar) ...[
                        const SizedBox(height: 18),

                        // ── Full Interactive Calendar ─────────────────────────
                        _buildFullCalendar(
                          isDark: isDark,
                          surfaceCard: surfaceCard,
                          surfaceRaised: surfaceRaised,
                          borderSubtle: borderSubtle,
                          textPrimary: textPrimary,
                          textSecondary: textSecondary,
                          textMuted: textMuted,
                          allHabits: allHabits,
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
                      ],

                      const SizedBox(height: 14),

                      if (_selectedFrequency != HabitFrequency.daily) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF14241C) : const Color(0xFFE8F5E9),
                            borderRadius: BorderRadius.circular(GameRadius.md),
                            border: Border.all(
                              color: isDark ? const Color(0xFF2D6A4F) : const Color(0xFFA3D9B8),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                _selectedFrequency == HabitFrequency.weekly
                                    ? Icons.date_range_rounded
                                    : Icons.calendar_month_rounded,
                                size: 16,
                                color: const Color(0xFF2D6A4F),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _selectedFrequency == HabitFrequency.weekly
                                      ? 'Weekly Schedule · Showing 7-day consistency rituals'
                                      : 'Monthly Schedule · Showing 30-day consistency rituals',
                                  style: TextStyle(
                                    fontFamily: GameTextStyles.bodyFamily,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],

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
            '${h.title}${h.completedDates.contains(Habit.formatDate(_selectedDate)) ? ', completed' : ''}, ${h.currentStreak} day streak',
        button: true,
        child: GestureDetector(
          onLongPress: () => _handleQuickAction(h),
          child: HabitCard(
            habit: h,
            targetDate: _selectedDate,
            onToggle: () => _handleHabitToggle(h),
            onQuickAction: () => _handleQuickAction(h),
          ),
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
    final selectedDateKey = Habit.formatDate(_selectedDate);
    final completedCount =
        habits.where((h) => h.completedDates.contains(selectedDateKey)).length;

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

  Widget _buildFullCalendar({
    required bool isDark,
    required Color surfaceCard,
    required Color surfaceRaised,
    required Color borderSubtle,
    required Color textPrimary,
    required Color textSecondary,
    required Color textMuted,
    required List<Habit> allHabits,
  }) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final activeHabits = allHabits.where((h) => !h.isArchived).toList();

    return Container(
      decoration: BoxDecoration(
        color: surfaceCard,
        borderRadius: BorderRadius.circular(GameRadius.xl),
        border: Border.all(color: borderSubtle, width: 0.8),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header: Month Title & View Switcher ──
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    DateFormat('MMMM yyyy').format(
                      _isCalendarExpanded ? _calendarMonth : _selectedDate,
                    ),
                    style: TextStyle(
                      fontFamily: GameTextStyles.displayFamily,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                  if (_isCalendarExpanded) ...[
                    const SizedBox(width: 4),
                    IconButton(
                      icon: const Icon(Icons.chevron_left_rounded, size: 20),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 28,
                        minHeight: 28,
                      ),
                      color: textSecondary,
                      tooltip: 'Previous month',
                      onPressed: () {
                        FeedbackService.lightTap();
                        setState(() {
                          _calendarMonth = DateTime(
                            _calendarMonth.year,
                            _calendarMonth.month - 1,
                            1,
                          );
                        });
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_right_rounded, size: 20),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 28,
                        minHeight: 28,
                      ),
                      color: textSecondary,
                      tooltip: 'Next month',
                      onPressed: () {
                        FeedbackService.lightTap();
                        setState(() {
                          _calendarMonth = DateTime(
                            _calendarMonth.year,
                            _calendarMonth.month + 1,
                            1,
                          );
                        });
                      },
                    ),
                  ],
                ],
              ),
              GestureDetector(
                onTap: () {
                  FeedbackService.lightTap();
                  setState(() {
                    _isCalendarExpanded = !_isCalendarExpanded;
                    if (_isCalendarExpanded) {
                      _calendarMonth = DateTime(
                        _selectedDate.year,
                        _selectedDate.month,
                        1,
                      );
                    }
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: surfaceRaised,
                    borderRadius: BorderRadius.circular(GameRadius.pill),
                    border: Border.all(color: borderSubtle, width: 0.8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _isCalendarExpanded
                            ? Icons.calendar_view_week_rounded
                            : Icons.calendar_month_rounded,
                        size: 14,
                        color: GameTheme.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _isCalendarExpanded ? 'Week' : 'Month',
                        style: TextStyle(
                          fontFamily: GameTextStyles.bodyFamily,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // ── Weekday Labels Header ──
          Row(
            children: const ['M', 'T', 'W', 'T', 'F', 'S', 'S'].map((day) {
              return Expanded(
                child: Center(
                  child: Text(
                    day,
                    style: TextStyle(
                      fontFamily: GameTextStyles.bodyFamily,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: textSecondary,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 8),

          // ── Calendar Body: Month Grid or Week Strip ──
          if (_isCalendarExpanded)
            _buildMonthCalendarGrid(
              today: today,
              isDark: isDark,
              surfaceRaised: surfaceRaised,
              textPrimary: textPrimary,
              textMuted: textMuted,
              activeHabits: activeHabits,
            )
          else
            _buildCompactWeekStrip(
              today: today,
              isDark: isDark,
              surfaceRaised: surfaceRaised,
              textPrimary: textPrimary,
              textSecondary: textSecondary,
              textMuted: textMuted,
              activeHabits: activeHabits,
            ),
        ],
      ),
    );
  }

  Widget _buildMonthCalendarGrid({
    required DateTime today,
    required bool isDark,
    required Color surfaceRaised,
    required Color textPrimary,
    required Color textMuted,
    required List<Habit> activeHabits,
  }) {
    final firstDay = DateTime(_calendarMonth.year, _calendarMonth.month, 1);
    final daysInMonth =
        DateTime(_calendarMonth.year, _calendarMonth.month + 1, 0).day;
    final leadingEmpty = firstDay.weekday - 1; // 1 = Mon -> 0 empty

    final List<DateTime?> allCells = List.generate(leadingEmpty, (_) => null);
    for (int d = 1; d <= daysInMonth; d++) {
      allCells.add(DateTime(_calendarMonth.year, _calendarMonth.month, d));
    }
    while (allCells.length % 7 != 0) {
      allCells.add(null);
    }

    final weeksCount = allCells.length ~/ 7;

    return Column(
      children: List.generate(weeksCount, (weekIdx) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            children: List.generate(7, (dayIdx) {
              final date = allCells[weekIdx * 7 + dayIdx];
              if (date == null) {
                return const Expanded(child: SizedBox(height: 38));
              }

              final isSelected = date.year == _selectedDate.year &&
                  date.month == _selectedDate.month &&
                  date.day == _selectedDate.day;
              final isToday = date.year == today.year &&
                  date.month == today.month &&
                  date.day == today.day;
              final dateKey = Habit.formatDate(date);
              final completedCount = activeHabits
                  .where((h) => h.completedDates.contains(dateKey))
                  .length;
              final hasCompleted = completedCount > 0;
              final allCompleted = activeHabits.isNotEmpty &&
                  completedCount >= activeHabits.length;

              return Expanded(
                child: GestureDetector(
                  onTap: () {
                    FeedbackService.lightTap();
                    setState(() => _selectedDate = date);
                  },
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    height: 38,
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isSelected
                                ? GameTheme.primary
                                : (isToday
                                    ? GameTheme.primary.withValues(alpha: 0.15)
                                    : Colors.transparent),
                            border: isToday && !isSelected
                                ? Border.all(
                                    color: GameTheme.primary,
                                    width: 1.2,
                                  )
                                : null,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '${date.day}',
                            style: TextStyle(
                              fontFamily: GameTextStyles.bodyFamily,
                              fontSize: 12,
                              fontWeight: isSelected || isToday
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isSelected
                                  ? Colors.white
                                  : (isToday
                                      ? GameTheme.primary
                                      : textPrimary),
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Container(
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: hasCompleted
                                ? (allCompleted
                                    ? GameTheme.primary
                                    : (isSelected
                                        ? GameTheme.primary
                                        : GameTheme.accentGold))
                                : Colors.transparent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        );
      }),
    );
  }

  Widget _buildCompactWeekStrip({
    required DateTime today,
    required bool isDark,
    required Color surfaceRaised,
    required Color textPrimary,
    required Color textSecondary,
    required Color textMuted,
    required List<Habit> activeHabits,
  }) {
    // Week anchored on _selectedDate (Mon..Sun)
    final startOfWeek =
        _selectedDate.subtract(Duration(days: _selectedDate.weekday - 1));
    final weekDays = List.generate(
      7,
      (i) => DateTime(
        startOfWeek.year,
        startOfWeek.month,
        startOfWeek.day + i,
      ),
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left_rounded, size: 20),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 24, minHeight: 32),
          color: textSecondary,
          tooltip: 'Previous week',
          onPressed: () {
            FeedbackService.lightTap();
            setState(() {
              _selectedDate = _selectedDate.subtract(const Duration(days: 7));
              _calendarMonth =
                  DateTime(_selectedDate.year, _selectedDate.month, 1);
            });
          },
        ),
        ...weekDays.map((date) {
          final isSelected = date.year == _selectedDate.year &&
              date.month == _selectedDate.month &&
              date.day == _selectedDate.day;
          final isToday = date.year == today.year &&
              date.month == today.month &&
              date.day == today.day;
          final dateKey = Habit.formatDate(date);
          final completedCount = activeHabits
              .where((h) => h.completedDates.contains(dateKey))
              .length;
          final hasCompleted = completedCount > 0;
          final allCompleted = activeHabits.isNotEmpty &&
              completedCount >= activeHabits.length;

          return GestureDetector(
            onTap: () {
              FeedbackService.lightTap();
              setState(() {
                _selectedDate = date;
                _calendarMonth = DateTime(date.year, date.month, 1);
              });
            },
            behavior: HitTestBehavior.opaque,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSelected
                        ? GameTheme.primary
                        : (isToday
                            ? GameTheme.primary.withValues(alpha: 0.15)
                            : Colors.transparent),
                    border: isToday && !isSelected
                        ? Border.all(
                            color: GameTheme.primary,
                            width: 1.2,
                          )
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '${date.day}',
                    style: TextStyle(
                      fontFamily: GameTextStyles.bodyFamily,
                      fontSize: 12.5,
                      fontWeight: isSelected || isToday
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: isSelected
                          ? Colors.white
                          : (isToday ? GameTheme.primary : textPrimary),
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: hasCompleted
                        ? (allCompleted
                            ? GameTheme.primary
                            : (isSelected
                                ? GameTheme.primary
                                : GameTheme.accentGold))
                        : Colors.transparent,
                  ),
                ),
              ],
            ),
          );
        }),
        IconButton(
          icon: const Icon(Icons.chevron_right_rounded, size: 20),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 24, minHeight: 32),
          color: textSecondary,
          tooltip: 'Next week',
          onPressed: () {
            FeedbackService.lightTap();
            setState(() {
              _selectedDate = _selectedDate.add(const Duration(days: 7));
              _calendarMonth =
                  DateTime(_selectedDate.year, _selectedDate.month, 1);
            });
          },
        ),
      ],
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
