import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../providers/app_providers.dart';
import '../../models/habit.dart';
import '../../core/constants/game_constants.dart';
import '../../core/theme/game_theme.dart';
import '../widgets/habit_card.dart';
import '../widgets/pet_evolution_dialog.dart';
import 'create_habit_page.dart';
import '../../services/feedback_service.dart';
import '../widgets/app_page_route.dart';

class HabitsScreen extends ConsumerStatefulWidget {
  final VoidCallback onNavigateToPro;

  const HabitsScreen({
    super.key,
    required this.onNavigateToPro,
  });

  @override
  ConsumerState<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends ConsumerState<HabitsScreen> {
  HabitFrequency _selectedFrequency = HabitFrequency.daily;
  CategoryItem? _selectedCategory;
  bool _showArchived = false;
  DateTime _selectedDate = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
  DateTime _visibleMonth = DateTime(DateTime.now().year, DateTime.now().month);
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool get _isToday {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return _selectedDate == today;
  }

  void _navigateToCreateHabit() {
    FocusScope.of(context).unfocus();
    Navigator.push(
      context,
      AppPageRoute(page: CreateHabitPage(initialFrequency: _selectedFrequency),
      ),
    );
  }

  void _handleHabitArchive(Habit habit) {
    ref.read(habitsProvider.notifier).toggleArchiveHabit(habit.id);
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        content: Text(
          habit.isArchived
              ? 'Quest "${habit.title}" restored to active.'
              : 'Quest "${habit.title}" archived.',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _handleHabitToggle(Habit habit) async {
    if (!_isToday) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          content: const Text('Switch to today to update quest completion.'),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }
    final wasCompleted = habit.isCompletedOnDate(_selectedDate);
    if (!wasCompleted) {
      FeedbackService.questComplete();
    } else {
      FeedbackService.lightTap();
    }
    final levelUpEvent = ref.read(habitsProvider.notifier).toggleHabit(
          habit.id,
          commitLevelUpImmediately: false,
        );

    if (!wasCompleted && mounted) {
      final petName = ref.read(petProvider).name;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: GameTheme.accentEmerald, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text('Quest completed! +${habit.xpReward} XP added to $petName.'),
              ),
            ],
          ),
          duration: const Duration(seconds: 2),
        ),
      );

      if (levelUpEvent != null && mounted) {
        FeedbackService.levelUp();
        await PetEvolutionDialog.show(
          context,
          pet: levelUpEvent.resultingPet,
          event: levelUpEvent,
        );
        if (mounted) {
          ref.read(petProvider.notifier).commitPendingPet(levelUpEvent.resultingPet);
        }
      }
    }
  }

  void _handleHabitEdit(Habit habit) {
    FocusScope.of(context).unfocus();
    Navigator.push(
      context,
      AppPageRoute(page: CreateHabitPage(
          initialFrequency: habit.frequency,
          habitToEdit: habit,),
      ),
    );
  }

  void _handleHabitDelete(Habit habit) {
    ref.read(habitsProvider.notifier).deleteHabit(habit.id);
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        content: Text('Quest "${habit.title}" deleted.'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  List<DateTime> _daysInVisibleMonthGrid() {
    final first = DateTime(_visibleMonth.year, _visibleMonth.month, 1);
    final daysInMonth = DateTime(_visibleMonth.year, _visibleMonth.month + 1, 0).day;
    // Monday-first grid (M T W T F S S)
    int leading = (first.weekday - DateTime.monday) % 7;
    if (leading < 0) leading += 7;
    final totalCells = ((leading + daysInMonth) <= 35) ? 35 : 42;
    final start = first.subtract(Duration(days: leading));
    return List.generate(totalCells, (i) => DateTime(start.year, start.month, start.day + i));
  }

  @override
  Widget build(BuildContext context) {
    final habits = ref.watch(habitsProvider);
    final profile = ref.watch(profileProvider);
    final allCategories = ref.watch(categoriesProvider);
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;

    final frequencyHabits = habits.where((h) => h.frequency == _selectedFrequency).toList();

    final categoryFiltered = _selectedCategory == null
        ? frequencyHabits
        : frequencyHabits.where((h) => h.category.id == _selectedCategory!.id).toList();

    final query = _searchQuery.trim().toLowerCase();
    final searched = query.isEmpty
        ? categoryFiltered
        : categoryFiltered.where((h) => h.title.toLowerCase().contains(query)).toList();

    final activeHabits = searched.where((h) => !h.isArchived).toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    final archivedHabits = searched.where((h) => h.isArchived).toList();

    final dailyHabitsForDate = habits
        .where((h) => h.frequency == HabitFrequency.daily && !h.isArchived)
        .toList();
    final completedOnSelected = dailyHabitsForDate.where((h) => h.isCompletedOnDate(_selectedDate)).length;
    final selectedLabel = DateFormat('EEE, MMM d').format(_selectedDate);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary;
    final textSecondary = isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary;
    final surfaceColor = isDark ? GameTheme.darkSurfaceCard : GameTheme.lightSurfaceCard;
    final containerBg = isDark ? GameTheme.darkSurface : GameTheme.lightSurface;
    final borderColor = isDark ? GameTheme.darkSurfaceBorder : GameTheme.lightSurfaceBorder;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      floatingActionButton: keyboardOpen
          ? null
          : FloatingActionButton(
              onPressed: _navigateToCreateHabit,
              backgroundColor: GameTheme.primary,
              foregroundColor: Colors.white,
              child: const Icon(Icons.add_rounded),
            ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (_isSearching)
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        autofocus: true,
                        onChanged: (v) => setState(() => _searchQuery = v),
                        decoration: InputDecoration(
                          hintText: 'Search quests...',
                          isDense: true,
                          prefixIcon: const Icon(Icons.search_rounded, size: 18),
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () {
                              setState(() {
                                _isSearching = false;
                                _searchQuery = '';
                                _searchController.clear();
                              });
                              FocusScope.of(context).unfocus();
                            },
                          ),
                          filled: true,
                          fillColor: containerBg,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(color: borderColor),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(color: borderColor),
                          ),
                        ),
                      ),
                    )
                  else ...[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Quests',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.6,
                              color: textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _isToday
                                ? '${dailyHabitsForDate.where((h) => h.isCompletedOnDate(_selectedDate)).length} of ${dailyHabitsForDate.length} completed today'
                                : '$selectedLabel selected',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => setState(() => _isSearching = true),
                      icon: const Icon(Icons.search_rounded),
                      tooltip: 'Search',
                    ),
                    if (profile.isPro)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: GameTheme.accentGold.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: isDark ? GameTheme.accentGold : const Color(0xFFD97706),
                          ),
                        ),
                        child: Text(
                          'PRO',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                            color: isDark ? GameTheme.accentGold : const Color(0xFFD97706),
                            letterSpacing: 0.5,
                          ),
                        ),
                      )
                    else
                      InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: widget.onNavigateToPro,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF3B2A05) : const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isDark ? GameTheme.accentGold : const Color(0xFFD97706),
                            ),
                          ),
                          child: Text(
                            'PRO',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: isDark ? GameTheme.accentGold : const Color(0xFFD97706),
                            ),
                          ),
                        ),
                      ),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              _buildCalendarCard(isDark, textPrimary, textSecondary, surfaceColor, borderColor, completedOnSelected, dailyHabitsForDate.length),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: containerBg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: borderColor),
                ),
                child: Row(
                  children: HabitFrequency.values.map((freq) {
                    final isSelected = _selectedFrequency == freq;
                    return Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(6),
                        onTap: () => setState(() => _selectedFrequency = freq),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isSelected ? surfaceColor : Colors.transparent,
                            borderRadius: BorderRadius.circular(6),
                            border: isSelected ? Border.all(color: borderColor) : null,
                          ),
                          child: Text(
                            freq.displayName,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                              color: isSelected ? textPrimary : GameTheme.textMuted,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 0),
                child: Row(
                  children: [
                    FilterChip(
                      label: Text('All (${searched.length})'),
                      selected: _selectedCategory == null,
                      onSelected: (_) => setState(() => _selectedCategory = null),
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: _selectedCategory == null ? FontWeight.w800 : FontWeight.w500,
                        color: _selectedCategory == null ? Colors.white : textSecondary,
                      ),
                      backgroundColor: surfaceColor,
                      selectedColor: GameTheme.primary,
                      checkmarkColor: Colors.white,
                      side: BorderSide(
                        color: _selectedCategory == null ? GameTheme.primary : borderColor,
                      ),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                    const SizedBox(width: 8),
                    ...allCategories.map((cat) {
                      final isSelected = _selectedCategory?.id == cat.id;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(width: 8, height: 8, decoration: BoxDecoration(color: cat.color, shape: BoxShape.circle)),
                              const SizedBox(width: 6),
                              Text(cat.name),
                            ],
                          ),
                          selected: isSelected,
                          onSelected: (_) => setState(() => _selectedCategory = isSelected ? null : cat),
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                            color: isSelected ? Colors.white : textSecondary,
                          ),
                          backgroundColor: surfaceColor,
                          selectedColor: cat.color,
                          checkmarkColor: Colors.white,
                          side: BorderSide(color: isSelected ? cat.color : borderColor),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              if (!_isToday)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: surfaceColor,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: borderColor),
                  ),
                  child: Text(
                    '$selectedLabel · $completedOnSelected of ${dailyHabitsForDate.length} daily habits completed'
                    '${completedOnSelected == 0 ? ' · No completions recorded.' : '.'}',
                    style: TextStyle(fontSize: 12.5, color: textSecondary, fontWeight: FontWeight.w600),
                  ),
                ),
              if (activeHabits.isEmpty && archivedHabits.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Column(
                    children: [
                      Icon(Icons.checklist_rounded, size: 36, color: textSecondary.withValues(alpha: 0.4)),
                      const SizedBox(height: 8),
                      Text(
                        query.isNotEmpty
                            ? 'No quests match "$_searchQuery".'
                            : 'No ${_selectedFrequency.displayName.toLowerCase()} habits yet.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: textSecondary, fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                )
              else ...[
                _isToday
                    ? ReorderableListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: activeHabits.length,
                        buildDefaultDragHandles: true,
                        onReorderItem: (oldIdx, newIdx) {
                          final habitToMove = activeHabits[oldIdx];
                          final targetHabit = activeHabits[newIdx];
                          final masterOldIdx = habits.indexOf(habitToMove);
                          final masterNewIdx = habits.indexOf(targetHabit);
                          if (masterOldIdx != -1 && masterNewIdx != -1) {
                            ref.read(habitsProvider.notifier).reorderHabits(masterOldIdx, masterNewIdx);
                          }
                        },
                        itemBuilder: (context, index) {
                          final habit = activeHabits[index];
                          return KeyedSubtree(
                            key: ValueKey(habit.id),
                            child: HabitCard(
                              habit: habit,
                              viewDate: _selectedDate,
                              canToggle: _isToday,
                              onToggle: () => _handleHabitToggle(habit),
                              onEdit: () => _handleHabitEdit(habit),
                              onArchive: () => _handleHabitArchive(habit),
                              onDelete: () => _handleHabitDelete(habit),
                            ),
                          );
                        },
                      )
                    : ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: activeHabits.length,
                        itemBuilder: (context, index) {
                          final habit = activeHabits[index];
                          return HabitCard(
                            key: ValueKey(habit.id),
                            habit: habit,
                            viewDate: _selectedDate,
                            canToggle: false,
                            onToggle: () => _handleHabitToggle(habit),
                            onEdit: () => _handleHabitEdit(habit),
                            onArchive: () => _handleHabitArchive(habit),
                            onDelete: () => _handleHabitDelete(habit),
                          );
                        },
                      ),
                if (archivedHabits.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => setState(() => _showArchived = !_showArchived),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                      child: Row(
                        children: [
                          Icon(
                            _showArchived ? Icons.keyboard_arrow_down_rounded : Icons.keyboard_arrow_right_rounded,
                            size: 18,
                            color: GameTheme.textMuted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Archived Quests (${archivedHabits.length})',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: GameTheme.textMuted),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_showArchived)
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: archivedHabits.length,
                      itemBuilder: (context, index) {
                        final habit = archivedHabits[index];
                        return HabitCard(
                          habit: habit,
                          viewDate: _selectedDate,
                          canToggle: _isToday,
                          onToggle: () => _handleHabitToggle(habit),
                          onEdit: () => _handleHabitEdit(habit),
                          onArchive: () => _handleHabitArchive(habit),
                          onDelete: () => _handleHabitDelete(habit),
                        );
                      },
                    ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCalendarCard(bool isDark, Color textPrimary, Color textSecondary, Color surfaceColor, Color borderColor, int completed, int total) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final days = _daysInVisibleMonthGrid();
    final monthLabel = DateFormat('MMMM yyyy').format(_visibleMonth);
    const weekLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => setState(() => _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month - 1)),
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Text(monthLabel, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: textPrimary)),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => setState(() => _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + 1)),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: weekLabels.map((l) => Expanded(child: Center(child: Text(l, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: GameTheme.textMuted))))).toList(),
          ),
          const SizedBox(height: 6),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: days.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7, mainAxisSpacing: 4, crossAxisSpacing: 4),
            itemBuilder: (context, i) {
              final d = days[i];
              final inMonth = d.month == _visibleMonth.month;
              final isSelected = d == _selectedDate;
              final isToday = d == today;
              final future = d.isAfter(today);
              Color bg = Colors.transparent;
              Color fg = inMonth ? textPrimary : GameTheme.textMuted.withValues(alpha: 0.5);
              Border? border;
              if (isSelected) {
                bg = GameTheme.primary;
                fg = Colors.white;
              } else if (isToday) {
                border = Border.all(color: GameTheme.primary, width: 1.5);
                fg = GameTheme.primary;
              }
              return InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: future ? null : () => setState(() => _selectedDate = d),
                child: Container(
                  decoration: BoxDecoration(color: bg, shape: BoxShape.circle, border: border),
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${d.day}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: (isSelected || isToday) ? FontWeight.w800 : FontWeight.w600,
                          color: future ? GameTheme.textMuted.withValues(alpha: 0.35) : fg,
                        ),
                      ),
                      if (isToday && !isSelected)
                        Container(width: 4, height: 4, margin: const EdgeInsets.only(top: 1), decoration: const BoxDecoration(color: GameTheme.primary, shape: BoxShape.circle)),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '${DateFormat('EEE, MMM d').format(_selectedDate)} · $completed of $total daily habits completed',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}
