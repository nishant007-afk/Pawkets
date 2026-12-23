import 'dart:async';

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
import '../widgets/pawkets_mascot.dart';
import 'create_habit_page.dart';
import 'archived_habits_screen.dart';

class HabitsScreen extends ConsumerStatefulWidget {
  const HabitsScreen({super.key});

  @override
  ConsumerState<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends ConsumerState<HabitsScreen> {
  HabitFrequency _selectedFrequency = HabitFrequency.daily;
  CategoryItem? _selectedCategory;
  bool _isSearchOpen = false;
  String _searchQuery = '';
  late final TextEditingController _searchController;
  late final FocusNode _searchFocusNode;
  DateTime _selectedDate = DateTime.now();
  late DateTime _calendarMonth;
  bool _isCalendarExpanded = false;
  Timer? _dayTimer;
  late String _todayKey;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _searchFocusNode = FocusNode();
    final now = DateTime.now();
    _calendarMonth = DateTime(now.year, now.month, 1);
    _todayKey = Habit.formatDate(now);
    _dayTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (!mounted) return;
      final newKey = Habit.formatDate(DateTime.now());
      if (newKey != _todayKey) {
        final oldKey = _todayKey;
        setState(() {
          _todayKey = newKey;
          if (Habit.formatDate(_selectedDate) == oldKey) {
            _selectedDate = DateTime.now();
            _calendarMonth = DateTime(
              _selectedDate.year,
              _selectedDate.month,
              1,
            );
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _dayTimer?.cancel();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _navigateToCreateHabit() {
    FeedbackService.lightTap();
    Navigator.push(
      context,
      GameTheme.smoothRoute(
        CreateHabitPage(initialFrequency: _selectedFrequency),
      ),
    );
  }

  /// The next week/month is only reachable while it still holds a day that
  /// can be picked - a day in the future cannot be completed.
  bool get _canGoForward {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (_isCalendarExpanded) {
      final nextMonth = DateTime(
        _calendarMonth.year,
        _calendarMonth.month + 1,
        1,
      );
      return !nextMonth.isAfter(today);
    }
    final nextWeekStart = Habit.weekStart(_selectedDate)
        .add(const Duration(days: 7));
    return !nextWeekStart.isAfter(today);
  }

  void _handleHabitToggle(Habit habit) {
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
      targetDate: _selectedDate,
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
    final textPrimary = GameTheme.textPrimaryOf(isDark);
    final textSecondary = GameTheme.textSecondaryOf(isDark);
    final textMuted = GameTheme.textMutedOf(isDark);
    final surfaceCard = GameTheme.surfaceOf(isDark);
    final surfaceRaised = GameTheme.surfaceElevatedOf(isDark);
    final borderSubtle = GameTheme.borderOf(isDark);
    final primaryCol = GameTheme.primaryOf(isDark);
    final onPrimaryCol = GameTheme.onPrimaryOf(isDark);

    // Filter by frequency / schedule view
    final freqHabits = allHabits.where((h) {
      if (_selectedFrequency == HabitFrequency.daily) {
        return h.frequency == HabitFrequency.daily;
      } else if (_selectedFrequency == HabitFrequency.weekly) {
        return h.frequency == HabitFrequency.weekly ||
            h.frequency == HabitFrequency.daily;
      } else {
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
    final isSelectedToday = selectedDateKey == Habit.formatDate(DateTime.now());
    final completedForDateCount = activeHabits
        .where((h) => h.completedDates.contains(selectedDateKey))
        .length;

    final isKeyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;
    final hideCalendar = _isSearchOpen || isKeyboardOpen;

    return Scaffold(
      body: Stack(
        children: [
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                // Pinned Header (has Search, Archive & Jump to Today controls)
                // No BackdropFilter here: blurring the pinned header over the
                // scrolling list re-blurs on every scroll frame. A near-solid
                // fill reads the same without the save-layer cost.
                Container(
                  color: GameTheme.canvasOf(isDark).withValues(alpha: 0.97),
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Header Title & Actions ─────────────────────────────
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Routines",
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
                                AnimatedSize(
                                  duration: const Duration(milliseconds: 200),
                                  curve: Curves.easeOutCubic,
                                  alignment: Alignment.topLeft,
                                  child: AnimatedOpacity(
                                    opacity: isSelectedToday ? 0.0 : 1.0,
                                    duration: const Duration(milliseconds: 180),
                                    child: isSelectedToday
                                        ? const SizedBox.shrink()
                                        : Padding(
                                            padding: const EdgeInsets.only(
                                              top: 6,
                                            ),
                                            child: GestureDetector(
                                              onTap: () {
                                                FeedbackService.lightTap();
                                                setState(() {
                                                  _selectedDate =
                                                      DateTime.now();
                                                  _calendarMonth = DateTime(
                                                    _selectedDate.year,
                                                    _selectedDate.month,
                                                    1,
                                                  );
                                                });
                                              },
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 9,
                                                      vertical: 3.5,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: primaryCol.withValues(
                                                    alpha: 0.14,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        GameRadius.pill,
                                                      ),
                                                  border: Border.all(
                                                    color: primaryCol
                                                        .withValues(
                                                          alpha: 0.30,
                                                        ),
                                                    width: 0.8,
                                                  ),
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Icon(
                                                      Icons.today_rounded,
                                                      size: 13,
                                                      color: primaryCol,
                                                    ),
                                                    const SizedBox(width: 4),
                                                    Text(
                                                      'Jump to Today',
                                                      style: TextStyle(
                                                        fontFamily:
                                                            GameTextStyles
                                                                .bodyFamily,
                                                        fontSize: 11.5,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: primaryCol,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                  ),
                                ),
                              ],
                            ),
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
                                        ? primaryCol
                                        : textSecondary,
                                    size: 22,
                                  ),
                                  tooltip: 'Search Habits',
                                  onPressed: () {
                                    FeedbackService.lightTap();
                                    setState(() {
                                      _isSearchOpen = !_isSearchOpen;
                                      if (!_isSearchOpen) {
                                        _searchQuery = '';
                                        _searchController.clear();
                                        _searchFocusNode.unfocus();
                                      } else {
                                        WidgetsBinding.instance
                                            .addPostFrameCallback((_) {
                                              if (mounted && _isSearchOpen) {
                                                _searchFocusNode.requestFocus();
                                              }
                                            });
                                      }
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
                                      GameTheme.smoothRoute(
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

                      // ── Symmetrical Collapsible Search Bar ─────────────────────────────
                      AnimatedCrossFade(
                        duration: const Duration(milliseconds: 240),
                        firstCurve: Curves.easeOutCubic,
                        secondCurve: Curves.easeInCubic,
                        sizeCurve: Curves.easeOutCubic,
                        crossFadeState: _isSearchOpen
                            ? CrossFadeState.showFirst
                            : CrossFadeState.showSecond,
                        firstChild: Padding(
                          padding: const EdgeInsets.only(top: 10, bottom: 4),
                          child: TextField(
                            controller: _searchController,
                            focusNode: _searchFocusNode,
                            style: TextStyle(
                              fontFamily: GameTextStyles.bodyFamily,
                              fontSize: 13.5,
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
                              suffixIcon: _searchQuery.isNotEmpty
                                  ? IconButton(
                                      icon: Icon(
                                        Icons.close_rounded,
                                        size: 17,
                                        color: textSecondary,
                                      ),
                                      tooltip: 'Clear search',
                                      onPressed: () {
                                        FeedbackService.lightTap();
                                        _searchController.clear();
                                        setState(() => _searchQuery = '');
                                      },
                                    )
                                  : null,
                              filled: true,
                              fillColor: surfaceRaised,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                  GameRadius.lg,
                                ),
                                borderSide: BorderSide(color: borderSubtle),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                  GameRadius.lg,
                                ),
                                borderSide: BorderSide(color: borderSubtle),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                  GameRadius.lg,
                                ),
                                borderSide: BorderSide(
                                  color: primaryCol,
                                  width: 1.5,
                                ),
                              ),
                            ),
                            onChanged: (val) =>
                                setState(() => _searchQuery = val),
                          ),
                        ),
                        secondChild: const SizedBox(
                          width: double.infinity,
                          height: 0,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    key: const ValueKey('habits-content'),
                    physics: const ClampingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      20,
                      6,
                      20,
                      GameTheme.navBarClearance(context),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRect(
                          child: AnimatedSize(
                            duration: const Duration(milliseconds: 240),
                            curve: Curves.easeOutCubic,
                            alignment: Alignment.topCenter,
                            child: AnimatedOpacity(
                              opacity: hideCalendar ? 0.0 : 1.0,
                              duration: const Duration(milliseconds: 180),
                              child: hideCalendar
                                  ? const SizedBox(
                                      width: double.infinity,
                                      height: 0,
                                    )
                                  : Column(
                                      children: [
                                        const SizedBox(height: 16),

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

                                        const SizedBox(height: 16),

                                        // ── Frequency Tabs (Daily, Weekly, Monthly) with Animated Sliding Pill ────────────
                                        Container(
                                          height: 44,
                                          padding: const EdgeInsets.all(4),
                                          decoration: BoxDecoration(
                                            color: surfaceRaised,
                                            borderRadius: BorderRadius.circular(
                                              GameRadius.lg,
                                            ),
                                            border: Border.all(
                                              color: borderSubtle,
                                              width: 0.8,
                                            ),
                                          ),
                                          child: LayoutBuilder(
                                            builder: (context, constraints) {
                                              final totalWidth =
                                                  constraints.maxWidth;
                                              final pillWidth = totalWidth / 3;
                                              final selectedIndex =
                                                  _selectedFrequency.index;

                                              return Stack(
                                                children: [
                                                  AnimatedPositioned(
                                                    duration: const Duration(
                                                      milliseconds: 240,
                                                    ),
                                                    curve: Curves.easeOutCubic,
                                                    left:
                                                        selectedIndex *
                                                        pillWidth,
                                                    top: 0,
                                                    width: pillWidth,
                                                    height: 36,
                                                    child: Container(
                                                      decoration: BoxDecoration(
                                                        color: surfaceCard,
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              GameRadius.md,
                                                            ),
                                                        border: Border.all(
                                                          color: borderSubtle,
                                                          width: 0.8,
                                                        ),
                                                        boxShadow: [
                                                          BoxShadow(
                                                            color: Colors.black
                                                                .withValues(
                                                                  alpha: isDark
                                                                      ? 0.3
                                                                      : 0.06,
                                                                ),
                                                            blurRadius: 4,
                                                            offset:
                                                                const Offset(
                                                                  0,
                                                                  1.5,
                                                                ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ),
                                                  Row(
                                                    children: HabitFrequency.values.map((
                                                      freq,
                                                    ) {
                                                      final isSelected =
                                                          _selectedFrequency ==
                                                          freq;
                                                      return Expanded(
                                                        child: GestureDetector(
                                                          onTap: () {
                                                            FeedbackService.lightTap();
                                                            setState(
                                                              () =>
                                                                  _selectedFrequency =
                                                                      freq,
                                                            );
                                                          },
                                                          behavior:
                                                              HitTestBehavior
                                                                  .opaque,
                                                          child: Container(
                                                            height: 36,
                                                            alignment: Alignment
                                                                .center,
                                                            child: Text(
                                                              freq.displayName,
                                                              style: TextStyle(
                                                                fontFamily:
                                                                    GameTextStyles
                                                                        .bodyFamily,
                                                                fontSize: 12.5,
                                                                fontWeight:
                                                                    isSelected
                                                                    ? FontWeight
                                                                          .w800
                                                                    : FontWeight
                                                                          .w600,
                                                                color:
                                                                    isSelected
                                                                    ? primaryCol
                                                                    : textSecondary,
                                                              ),
                                                            ),
                                                          ),
                                                        ),
                                                      );
                                                    }).toList(),
                                                  ),
                                                ],
                                              );
                                            },
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 14),

                        // ── Category Filter Chips ─────────────────────────────
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          physics: const ClampingScrollPhysics(),
                          padding: const EdgeInsets.only(right: 20),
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

                        const SizedBox(height: 20),

                        _buildSelectedDayHeader(
                          isDark: isDark,
                          textPrimary: textPrimary,
                          textSecondary: textSecondary,
                          activeHabits: activeHabits,
                        ),
                        const SizedBox(height: 12),

                        // ── Habits Routine Stacks ──────────────────────────────
                        if (activeHabits.isEmpty) ...[
                          _buildEmptyState(
                            _searchQuery.isNotEmpty
                                ? 'No habits match "$_searchQuery".'
                                : 'No habits here yet. Tap + to create one.',
                            textMuted,
                            isDark,
                          ),
                        ] else if (_selectedFrequency ==
                            HabitFrequency.daily) ...[
                          if (morningHabits.isNotEmpty) ...[
                            _buildRoutineGroup(
                              'Morning Routine',
                              morningHabits,
                              textPrimary,
                              textMuted,
                            ),
                            const SizedBox(height: 18),
                          ],
                          if (afternoonHabits.isNotEmpty) ...[
                            _buildRoutineGroup(
                              'Midday Focus',
                              afternoonHabits,
                              textPrimary,
                              textMuted,
                            ),
                            const SizedBox(height: 18),
                          ],
                          if (eveningHabits.isNotEmpty) ...[
                            _buildRoutineGroup(
                              'Evening Reflection',
                              eveningHabits,
                              textPrimary,
                              textMuted,
                            ),
                            const SizedBox(height: 18),
                          ],
                          if (anytimeHabits.isNotEmpty) ...[
                            _buildRoutineGroup(
                              'Anytime Tasks',
                              anytimeHabits,
                              textPrimary,
                              textMuted,
                            ),
                            const SizedBox(height: 18),
                          ],
                        ] else ...[
                          for (final h in activeHabits) ...[
                            _buildHabitItem(h),
                            const SizedBox(height: 10),
                          ],
                        ],

                        const SizedBox(height: 14),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (activeHabits.isNotEmpty && !hideCalendar)
            Positioned(
              right: 20,
              bottom: GameTheme.navBarClearance(context) + 8,
              child: Semantics(
                label: 'Add new habit',
                button: true,
                child: FloatingActionButton(
                  onPressed: _navigateToCreateHabit,
                  backgroundColor: primaryCol,
                  foregroundColor: onPrimaryCol,
                  elevation: 3,
                  shape: const CircleBorder(),
                  child: const Icon(Icons.add_rounded, size: 26),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHabitItem(Habit h) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final completeCol = GameTheme.forestOf(isDark);
    final optionsCol = GameTheme.amberText(isDark);

    return Dismissible(
      key: ValueKey('habit_${h.id}'),
      direction: DismissDirection.horizontal,
      background: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 20),
        decoration: BoxDecoration(
          color: completeCol.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(GameRadius.lg),
        ),
        child: Row(
          children: [
            Icon(Icons.check_circle_rounded, color: completeCol, size: 22),
            const SizedBox(width: 8),
            Text(
              'Complete',
              style: TextStyle(
                fontFamily: GameTextStyles.bodyFamily,
                fontWeight: FontWeight.w700,
                color: completeCol,
              ),
            ),
          ],
        ),
      ),
      secondaryBackground: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: GameTheme.amberFill(isDark),
          borderRadius: BorderRadius.circular(GameRadius.lg),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              'Options',
              style: TextStyle(
                fontFamily: GameTextStyles.bodyFamily,
                fontWeight: FontWeight.w700,
                color: optionsCol,
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.more_horiz_rounded, color: optionsCol, size: 22),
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

  Widget _buildSelectedDayHeader({
    required bool isDark,
    required Color textPrimary,
    required Color textSecondary,
    required List<Habit> activeHabits,
  }) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selected = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
    );
    final isToday = selected == today;
    final isYesterday = selected == today.subtract(const Duration(days: 1));
    final selectedKey = Habit.formatDate(selected);
    final completedCount = activeHabits
        .where((h) => h.completedDates.contains(selectedKey))
        .length;
    final total = activeHabits.length;
    final primary = GameTheme.primaryOf(isDark);

    String label;
    if (isToday) {
      label = 'Today';
    } else if (isYesterday) {
      label = 'Yesterday';
    } else {
      label = DateFormat('EEE, MMM d').format(selected);
    }

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontFamily: GameTextStyles.displayFamily,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                total == 0
                    ? 'No habits for this day'
                    : '$completedCount of $total completed',
                style: TextStyle(
                  fontFamily: GameTextStyles.bodyFamily,
                  fontSize: 12,
                  color: textSecondary,
                ),
              ),
            ],
          ),
        ),
        if (!isToday)
          TextButton(
            onPressed: () {
              FeedbackService.lightTap();
              setState(() {
                _selectedDate = DateTime.now();
                _calendarMonth = DateTime(now.year, now.month, 1);
              });
            },
            style: TextButton.styleFrom(
              foregroundColor: primary,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: const Size(0, 36),
            ),
            child: const Text(
              'Today',
              style: TextStyle(
                fontFamily: GameTextStyles.bodyFamily,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildRoutineGroup(
    String title,
    List<Habit> habits,
    Color textPrimary,
    Color textMuted,
  ) {
    final selectedDateKey = Habit.formatDate(_selectedDate);
    final completedCount = habits
        .where((h) => h.completedDates.contains(selectedDateKey))
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: GameTextStyles.bodyFamily,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
                color: textPrimary,
              ),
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
          const SizedBox(height: 8),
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
        border: Border.all(color: borderSubtle, width: 1.0),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: GestureDetector(
                behavior: HitTestBehavior.opaque,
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
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                      DateFormat('MMMM yyyy').format(
                        _isCalendarExpanded ? _calendarMonth : _selectedDate,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: GameTextStyles.displayFamily,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                    ),
                    const SizedBox(width: 4),
                    AnimatedRotation(
                      turns: _isCalendarExpanded ? 0.5 : 0.0,
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 20,
                        color: textSecondary,
                      ),
                    ),
                  ],
                ),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left_rounded, size: 22),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    color: textSecondary,
                    tooltip: _isCalendarExpanded
                        ? 'Previous month'
                        : 'Previous week',
                    onPressed: () {
                      FeedbackService.lightTap();
                      setState(() {
                        if (_isCalendarExpanded) {
                          _calendarMonth = DateTime(
                            _calendarMonth.year,
                            _calendarMonth.month - 1,
                            1,
                          );
                        } else {
                          _selectedDate = _selectedDate.subtract(
                            const Duration(days: 7),
                          );
                          _calendarMonth = DateTime(
                            _selectedDate.year,
                            _selectedDate.month,
                            1,
                          );
                        }
                      });
                    },
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    icon: const Icon(Icons.chevron_right_rounded, size: 22),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    color: textSecondary,
                    tooltip: _isCalendarExpanded ? 'Next month' : 'Next week',
                    onPressed: _canGoForward
                        ? () {
                            FeedbackService.lightTap();
                            setState(() {
                              if (_isCalendarExpanded) {
                                _calendarMonth = DateTime(
                                  _calendarMonth.year,
                                  _calendarMonth.month + 1,
                                  1,
                                );
                              } else {
                                _selectedDate = _selectedDate.add(
                                  const Duration(days: 7),
                                );
                                _calendarMonth = DateTime(
                                  _selectedDate.year,
                                  _selectedDate.month,
                                  1,
                                );
                              }
                            });
                          }
                        : null,
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 10),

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

          const SizedBox(height: 6),

          LayoutBuilder(
            builder: (context, constraints) {
              final firstDay = DateTime(
                _calendarMonth.year,
                _calendarMonth.month,
                1,
              );
              final daysInMonth = DateTime(
                _calendarMonth.year,
                _calendarMonth.month + 1,
                0,
              ).day;
              final totalCells = (firstDay.weekday - 1) + daysInMonth;
              final weeksCount = (totalCells / 7).ceil();
              final targetHeight = _isCalendarExpanded
                  ? (weeksCount * 42.0)
                  : 44.0;

              return TweenAnimationBuilder<double>(
                tween: Tween<double>(end: targetHeight),
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeInOutCubic,
                builder: (context, animHeight, _) {
                  return SizedBox(
                    width: constraints.maxWidth,
                    height: animHeight,
                    child: ClipRect(
                      child: OverflowBox(
                        alignment: Alignment.topCenter,
                        minWidth: constraints.maxWidth,
                        maxWidth: constraints.maxWidth,
                        minHeight: 0,
                        maxHeight: double.infinity,
                        child: Stack(
                          alignment: Alignment.topCenter,
                          children: [
                            IgnorePointer(
                              ignoring: !_isCalendarExpanded,
                              child: AnimatedOpacity(
                                opacity: _isCalendarExpanded ? 1.0 : 0.0,
                                duration: const Duration(milliseconds: 200),
                                curve: Curves.easeOut,
                                child: _buildMonthCalendarGrid(
                                  today: today,
                                  isDark: isDark,
                                  surfaceRaised: surfaceRaised,
                                  textPrimary: textPrimary,
                                  textMuted: textMuted,
                                  activeHabits: activeHabits,
                                ),
                              ),
                            ),
                            IgnorePointer(
                              ignoring: _isCalendarExpanded,
                              child: AnimatedOpacity(
                                opacity: _isCalendarExpanded ? 0.0 : 1.0,
                                duration: const Duration(milliseconds: 200),
                                curve: Curves.easeOut,
                                child: _buildWeekCalendarRow(
                                  today: today,
                                  isDark: isDark,
                                  textPrimary: textPrimary,
                                  activeHabits: activeHabits,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildWeekCalendarRow({
    required DateTime today,
    required bool isDark,
    required Color textPrimary,
    required List<Habit> activeHabits,
  }) {
    final weekStart = Habit.weekStart(_selectedDate);
    final primaryCol = GameTheme.primaryOf(isDark);
    final onPrimaryCol = GameTheme.onPrimaryOf(isDark);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: List.generate(7, (dayIdx) {
          final date = weekStart.add(Duration(days: dayIdx));
          final isFuture = date.isAfter(today);
          final isSelected =
              !isFuture &&
              date.year == _selectedDate.year &&
              date.month == _selectedDate.month &&
              date.day == _selectedDate.day;
          final isToday =
              date.year == today.year &&
              date.month == today.month &&
              date.day == today.day;
          final dateKey = Habit.formatDate(date);
          // A habit only counts for days that are on or after its start.
          final eligible = activeHabits
              .where(
                (h) => Habit.formatDate(h.createdAt).compareTo(dateKey) <= 0,
              )
              .toList();
          final completedCount = eligible
              .where((h) => h.completedDates.contains(dateKey))
              .length;
          final hasCompleted = completedCount > 0;
          final allCompleted =
              eligible.isNotEmpty && completedCount >= eligible.length;

          return Expanded(
            child: GestureDetector(
              onTap: isFuture
                  ? null
                  : () {
                      FeedbackService.lightTap();
                      setState(() {
                        _selectedDate = date;
                        _calendarMonth = DateTime(date.year, date.month, 1);
                      });
                    },
              behavior: HitTestBehavior.opaque,
              child: SizedBox(
                height: 40,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isSelected
                            ? primaryCol
                            : (isToday
                                  ? primaryCol.withValues(alpha: 0.14)
                                  : Colors.transparent),
                        border: isToday && !isSelected
                            ? Border.all(
                                color: primaryCol.withValues(alpha: 0.55),
                                width: 1.2,
                              )
                            : null,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '${date.day}',
                        style: TextStyle(
                          fontFamily: GameTextStyles.bodyFamily,
                          fontSize: 13,
                          fontWeight: (isSelected || isToday)
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: isSelected
                              ? onPrimaryCol
                              : (isToday
                                    ? primaryCol
                                    : (isFuture
                                          ? textPrimary.withValues(alpha: 0.3)
                                          : textPrimary)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Container(
                      width: 4.5,
                      height: 4.5,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: allCompleted
                            ? GameTheme.forestOf(isDark)
                            : (hasCompleted
                                  ? primaryCol.withValues(alpha: 0.65)
                                  : Colors.transparent),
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
    final daysInMonth = DateTime(
      _calendarMonth.year,
      _calendarMonth.month + 1,
      0,
    ).day;
    final leadingEmpty = firstDay.weekday - 1;
    final primaryCol = GameTheme.primaryOf(isDark);
    final onPrimaryCol = GameTheme.onPrimaryOf(isDark);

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

              final isFuture = date.isAfter(today);
              final isSelected =
                  !isFuture &&
                  date.year == _selectedDate.year &&
                  date.month == _selectedDate.month &&
                  date.day == _selectedDate.day;
              final isToday =
                  date.year == today.year &&
                  date.month == today.month &&
                  date.day == today.day;
              final dateKey = Habit.formatDate(date);
              // A habit only counts for days that are on or after its start.
              final eligible = activeHabits
                  .where(
                    (h) =>
                        Habit.formatDate(h.createdAt).compareTo(dateKey) <= 0,
                  )
                  .toList();
              final completedCount = eligible
                  .where((h) => h.completedDates.contains(dateKey))
                  .length;
              final hasCompleted = completedCount > 0;
              final allCompleted =
                  eligible.isNotEmpty && completedCount >= eligible.length;

              return Expanded(
                child: GestureDetector(
                  onTap: isFuture
                      ? null
                      : () {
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
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isSelected
                                ? primaryCol
                                : (isToday
                                      ? primaryCol.withValues(alpha: 0.16)
                                      : Colors.transparent),
                            border: isToday && !isSelected
                                ? Border.all(color: primaryCol, width: 1.2)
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
                                  ? onPrimaryCol
                                  : (isToday
                                        ? primaryCol
                                        : (isFuture
                                              ? textPrimary.withValues(
                                                  alpha: 0.3,
                                                )
                                              : textPrimary)),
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
                                      ? GameTheme.forestOf(isDark)
                                      : (isSelected
                                            ? primaryCol
                                            : GameTheme.amberText(isDark)))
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

  Widget _buildCategoryChip({
    required String label,
    Color? dotColor,
    required bool isSelected,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    final primaryCol = GameTheme.primaryOf(isDark);
    final onPrimaryCol = GameTheme.onPrimaryOf(isDark);

    return GestureDetector(
      onTap: () {
        FeedbackService.lightTap();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? primaryCol : GameTheme.surfaceOf(isDark),
          borderRadius: BorderRadius.circular(GameRadius.md),
          border: Border.all(
            color: isSelected ? primaryCol : GameTheme.borderOf(isDark),
          ),
        ),
        child: Row(
          children: [
            if (dotColor != null) ...[
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: isSelected ? onPrimaryCol : dotColor,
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
                    ? onPrimaryCol
                    : GameTheme.textPrimaryOf(isDark),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(String msg, Color textMuted, bool isDark) {
    final surfaceCard = GameTheme.surfaceOf(isDark);
    final textPrimary = GameTheme.textPrimaryOf(isDark);
    final primaryCol = GameTheme.primaryOf(isDark);
    final onPrimaryCol = GameTheme.onPrimaryOf(isDark);
    final isSearching = _searchQuery.trim().isNotEmpty;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 20),
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: surfaceCard,
        borderRadius: BorderRadius.circular(GameRadius.xl),
        border: Border.all(color: GameTheme.borderOf(isDark)),
      ),
      child: Column(
        children: [
          PawketsMascot(
            size: 64,
            mood: isSearching ? MascotMood.curious : MascotMood.happy,
          ),
          const SizedBox(height: 14),
          Text(
            isSearching ? 'No Matching Habits' : 'No Habits Yet',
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
            onPressed: _navigateToCreateHabit,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text(
              'New Habit',
              style: TextStyle(
                fontFamily: GameTextStyles.bodyFamily,
                fontWeight: FontWeight.w700,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryCol,
              foregroundColor: onPrimaryCol,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(GameRadius.pill),
              ),
              elevation: 0,
            ),
          ),
        ],
      ),
    );
  }
}
