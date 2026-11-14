import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme/game_theme.dart';
import '../../models/habit.dart';
import '../../providers/app_providers.dart';
import '../widgets/app_page_route.dart';
import 'archived_habits_screen.dart';
import 'create_habit_page.dart';

class HabitsScreen extends ConsumerStatefulWidget {
  final VoidCallback onNavigateToPro;
  const HabitsScreen({super.key, required this.onNavigateToPro});

  @override
  ConsumerState<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends ConsumerState<HabitsScreen> {
  bool _showCalendar = true;
  bool _searchMode = false;
  final TextEditingController _search = TextEditingController();
  String _query = '';
  HabitFrequency _freq = HabitFrequency.daily;
  RoutinePlacement? _placement;
  String? _categoryId;
  DateTime _visibleMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _selectedDate = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day,
  );

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool get _isToday {
    final n = DateTime.now();
    return _selectedDate.year == n.year &&
        _selectedDate.month == n.month &&
        _selectedDate.day == n.day;
  }

  void _openNewHabit() => Navigator.push(
    context,
    AppPageRoute(page: CreateHabitPage(initialFrequency: _freq)),
  );

  void _clearFilters() {
    setState(() {
      _query = '';
      _search.clear();
      _placement = null;
      _categoryId = null;
    });
  }

  bool get _isFutureDate {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return _selectedDate.isAfter(today);
  }

  void _toggleHabit(Habit h) {
    if (!_isToday || _isFutureDate) return;
    ref.read(habitsProvider.notifier).toggleHabit(h.id);
  }

  @override
  Widget build(BuildContext context) {
    final habits = ref
        .watch(habitsProvider)
        .where((h) => !h.isArchived)
        .toList();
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
    final accent = isDark ? GameTheme.primary : GameTheme.lightPrimary;
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;

    final freqHabits = habits.where((h) => h.frequency == _freq).toList();
    final placementFiltered = _placement == null
        ? freqHabits
        : freqHabits.where((h) => h.routinePlacement == _placement).toList();
    final catFiltered = _categoryId == null
        ? placementFiltered
        : placementFiltered.where((h) => h.category.id == _categoryId).toList();
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? catFiltered
        : catFiltered.where((h) => h.title.toLowerCase().contains(q)).toList();

    final dailyHabits = habits
        .where((h) => h.frequency == HabitFrequency.daily)
        .toList();
    final selectedDone = dailyHabits
        .where((h) => h.isCompletedOnDate(_selectedDate))
        .length;
    final todayDone = dailyHabits.where((h) => h.isCompletedToday).length;
    final subtitle = _isToday
        ? '$todayDone of ${dailyHabits.length} done today'
        : DateFormat('EEE, MMM d').format(_selectedDate);

    final showFilters = !_searchMode;
    final showCalendarCard = _showCalendar && !_searchMode;

    return Scaffold(
      floatingActionButton: keyboardOpen
          ? null
          : FloatingActionButton(
              onPressed: _openNewHabit,
              backgroundColor: accent,
              foregroundColor: isDark ? const Color(0xFF0E1511) : Colors.white,
              child: const Icon(Icons.add),
            ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Routines',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.5,
                            color: textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: TextStyle(fontSize: 13, color: textSecondary),
                        ),
                      ],
                    ),
                  ),
                  _iconBtn(
                    Icons.event_note_outlined,
                    () => setState(() => _showCalendar = !_showCalendar),
                    isDark,
                    border,
                    active: _showCalendar,
                  ),
                  const SizedBox(width: 8),
                  _iconBtn(
                    Icons.search,
                    () => setState(() {
                      _searchMode = !_searchMode;
                      if (!_searchMode) _clearFilters();
                    }),
                    isDark,
                    border,
                    active: _searchMode,
                  ),
                  const SizedBox(width: 8),
                  _iconBtn(
                    Icons.inventory_2_outlined,
                    () {
                      FocusScope.of(context).unfocus();
                      ScaffoldMessenger.of(context).removeCurrentSnackBar();
                      Navigator.push(
                        context,
                        AppPageRoute(page: const ArchivedHabitsScreen()),
                      );
                    },
                    isDark,
                    border,
                  ),
                ],
              ),
            ),
            if (_searchMode)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TextField(
                  controller: _search,
                  autofocus: true,
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: 'Search',
                    isDense: true,
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(() {
                        _search.clear();
                        _query = '';
                        _searchMode = false;
                      }),
                    ),
                  ),
                ),
              ),
            Expanded(
              child: CustomScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      0,
                      16,
                      keyboardOpen ? 16 : 24,
                    ),
                    sliver: SliverList.list(
                      children: [
                        if (showCalendarCard)
                          _calendarCard(
                            dailyHabits,
                            selectedDone,
                            isDark,
                            textPrimary,
                            textSecondary,
                            surface,
                            border,
                            accent,
                          ),
                        if (showCalendarCard) const SizedBox(height: 10),
                        if (showFilters) ...[
                          _segmented(
                            ['Daily', 'Weekly', 'Monthly'],
                            [
                              HabitFrequency.daily,
                              HabitFrequency.weekly,
                              HabitFrequency.monthly,
                            ],
                            _freq,
                            (v) => setState(() => _freq = v),
                            isDark,
                            surface,
                            border,
                            textPrimary,
                          ),
                          const SizedBox(height: 10),
                          _chipRow(
                            [
                              _ChipOpt('All (${freqHabits.length})', null),
                              _ChipOpt('Morning', RoutinePlacement.morning),
                              _ChipOpt('Afternoon', RoutinePlacement.afternoon),
                              _ChipOpt('Evening', RoutinePlacement.evening),
                            ],
                            _placement,
                            (v) => setState(() => _placement = v),
                            isDark,
                            surface,
                            border,
                            accent,
                            textPrimary,
                            textSecondary,
                          ),
                          const SizedBox(height: 8),
                          _categoryChipRow(
                            freqHabits,
                            isDark,
                            surface,
                            border,
                            accent,
                            textPrimary,
                            textSecondary,
                          ),
                          const SizedBox(height: 10),
                        ],
                        if (filtered.isEmpty)
                          _emptyState(
                            isDark,
                            textPrimary,
                            textSecondary,
                            surface,
                            border,
                            accent,
                            hasQueryOrFilter:
                                q.isNotEmpty ||
                                _placement != null ||
                                _categoryId != null,
                          )
                        else
                          ...filtered.map(
                            (h) => _HabitRow(
                              habit: h,
                              isDark: isDark,
                              textPrimary: textPrimary,
                              textSecondary: textSecondary,
                              surface: surface,
                              border: border,
                              accent: accent,
                              isToday: _isToday,
                              selectedDate: _selectedDate,
                              onToggle: () => _toggleHabit(h),
                              onOpen: () => _openHabitActions(h),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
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

  Widget _emptyState(
    bool isDark,
    Color textPrimary,
    Color textSecondary,
    Color surface,
    Color border,
    Color accent, {
    required bool hasQueryOrFilter,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          Icon(
            hasQueryOrFilter ? Icons.search_off_rounded : Icons.eco_outlined,
            size: 34,
            color: textSecondary,
          ),
          const SizedBox(height: 10),
          Text(
            hasQueryOrFilter ? 'Nothing found' : 'No habits yet',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hasQueryOrFilter
                ? 'Try a different search or filter.'
                : 'Add a habit when you\'re ready.',
            textAlign: TextAlign.center,
            style: TextStyle(color: textSecondary),
          ),
          const SizedBox(height: 12),
          if (hasQueryOrFilter)
            OutlinedButton(
              onPressed: _clearFilters,
              child: const Text('Clear filters'),
            )
          else
            ElevatedButton.icon(
              onPressed: _openNewHabit,
              icon: const Icon(Icons.add),
              label: const Text('Add habit'),
            ),
        ],
      ),
    );
  }

  Widget _iconBtn(
    IconData icon,
    VoidCallback onTap,
    bool isDark,
    Color border, {
    bool active = false,
  }) {
    final accent = isDark ? GameTheme.primary : GameTheme.lightPrimary;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: active ? accent.withValues(alpha: 0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border),
        ),
        child: Icon(
          icon,
          size: 20,
          color: active
              ? accent
              : (isDark
                    ? GameTheme.darkTextSecondary
                    : GameTheme.lightTextSecondary),
        ),
      ),
    );
  }

  Widget _calendarCard(
    List<Habit> dailyHabits,
    int selectedDone,
    bool isDark,
    Color textPrimary,
    Color textSecondary,
    Color surface,
    Color border,
    Color accent,
  ) {
    final total = dailyHabits.length;
    final pct = total == 0 ? 0 : ((selectedDone / total) * 100).round();
    final startOfWeek = ref.read(storageServiceProvider).loadStartOfWeek();
    final days = _monthGrid(startOfWeek);
    final labels = startOfWeek == DateTime.sunday
        ? const ['S', 'M', 'T', 'W', 'T', 'F', 'S']
        : const ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => setState(
                  () => _visibleMonth = DateTime(
                    _visibleMonth.year,
                    _visibleMonth.month - 1,
                  ),
                ),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Center(
                  child: Text(
                    DateFormat('MMMM yyyy').format(_visibleMonth),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                ),
              ),
              IconButton(
                onPressed: () => setState(
                  () => _visibleMonth = DateTime(
                    _visibleMonth.year,
                    _visibleMonth.month + 1,
                  ),
                ),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          Row(
            children: labels
                .map(
                  (l) => Expanded(
                    child: Center(
                      child: Text(
                        l,
                        style: TextStyle(
                          fontSize: 12,
                          color: textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 6),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: days.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
            ),
            itemBuilder: (_, i) {
              final d = days[i];
              final inMonth = d.month == _visibleMonth.month;
              final selected = d == _selectedDate;
              final isT = d == today;
              final hasAny = dailyHabits.any((h) => h.isCompletedOnDate(d));
              final bg = selected
                  ? (isDark ? GameTheme.primary : GameTheme.lightPrimary)
                  : Colors.transparent;
              final fg = selected
                  ? (isDark ? const Color(0xFF0E1511) : Colors.white)
                  : (inMonth
                        ? textPrimary
                        : textSecondary.withValues(alpha: 0.4));
              return InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => setState(() => _selectedDate = d),
                child: Container(
                  decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${d.day}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: selected || isT
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: fg,
                        ),
                      ),
                      if (isT && !selected)
                        Container(
                          width: 4,
                          height: 4,
                          margin: const EdgeInsets.only(top: 2),
                          decoration: BoxDecoration(
                            color: accent,
                            shape: BoxShape.circle,
                          ),
                        ),
                      if (hasAny && !isT && !selected)
                        Container(
                          width: 4,
                          height: 4,
                          margin: const EdgeInsets.only(top: 2),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.8),
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: isDark
                  ? GameTheme.darkSurfaceElevated
                  : GameTheme.lightSurfaceElevated,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${DateFormat('EEE, MMM d').format(_selectedDate)} · $selectedDone of $total daily habits completed',
                    style: TextStyle(
                      fontSize: 12,
                      color: textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$pct%',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: accent,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<DateTime> _monthGrid(int startOfWeek) {
    final first = DateTime(_visibleMonth.year, _visibleMonth.month, 1);
    final daysInMonth = DateTime(
      _visibleMonth.year,
      _visibleMonth.month + 1,
      0,
    ).day;
    int lead = (first.weekday - startOfWeek) % 7;
    if (lead < 0) lead += 7;
    final total = (lead + daysInMonth) <= 35 ? 35 : 42;
    final start = first.subtract(Duration(days: lead));
    return List.generate(
      total,
      (i) => DateTime(start.year, start.month, start.day + i),
    );
  }

  Widget _segmented(
    List<String> labels,
    List<HabitFrequency> values,
    HabitFrequency selected,
    ValueChanged<HabitFrequency> onChanged,
    bool isDark,
    Color surface,
    Color border,
    Color textPrimary,
  ) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark
            ? GameTheme.darkSurfaceElevated
            : GameTheme.lightSurfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Row(
        children: List.generate(labels.length, (i) {
          final sel = values[i] == selected;
          return Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => onChanged(values[i]),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: sel ? surface : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  labels[i],
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                    color: sel
                        ? textPrimary
                        : (isDark
                              ? GameTheme.darkTextMuted
                              : GameTheme.lightTextMuted),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _chipRow(
    List<_ChipOpt> opts,
    RoutinePlacement? selected,
    ValueChanged<RoutinePlacement?> onChanged,
    bool isDark,
    Color surface,
    Color border,
    Color accent,
    Color textPrimary,
    Color textSecondary,
  ) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: opts.map((o) {
          final sel = o.value == selected;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(o.label),
              selected: sel,
              onSelected: (_) => onChanged(sel ? null : o.value),
              selectedColor: accent,
              labelStyle: TextStyle(
                color: sel
                    ? (isDark ? const Color(0xFF0E1511) : Colors.white)
                    : textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
              backgroundColor: surface,
              side: BorderSide(color: sel ? accent : border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _categoryChipRow(
    List<Habit> freqHabits,
    bool isDark,
    Color surface,
    Color border,
    Color accent,
    Color textPrimary,
    Color textSecondary,
  ) {
    final cats = {for (final h in freqHabits) h.category.id: h.category}.values
        .toList();
    if (cats.isEmpty) return const SizedBox.shrink();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Row(
        children: cats.map((c) {
          final count = freqHabits.where((h) => h.category.id == c.id).length;
          final sel = _categoryId == c.id;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text('${c.name} ($count)'),
              selected: sel,
              onSelected: (_) =>
                  setState(() => _categoryId = sel ? null : c.id),
              selectedColor: c.color.withValues(alpha: 0.2),
              labelStyle: TextStyle(
                color: sel ? c.color : textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
              backgroundColor: surface,
              side: BorderSide(color: sel ? c.color : border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _HabitRow extends StatefulWidget {
  final Habit habit;
  final bool isDark;
  final Color textPrimary;
  final Color textSecondary;
  final Color surface;
  final Color border;
  final Color accent;
  final bool isToday;
  final DateTime selectedDate;
  final VoidCallback onToggle;
  final VoidCallback onOpen;
  const _HabitRow({
    required this.habit,
    required this.isDark,
    required this.textPrimary,
    required this.textSecondary,
    required this.surface,
    required this.border,
    required this.accent,
    required this.isToday,
    required this.selectedDate,
    required this.onToggle,
    required this.onOpen,
  });
  @override
  State<_HabitRow> createState() => _HabitRowState();
}

class _HabitRowState extends State<_HabitRow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  bool _pendingComplete = false;
  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _tap() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final isFuture = widget.selectedDate.isAfter(today);
    if (!widget.isToday || isFuture) return;
    final was =
        widget.habit.isCompletedOnDate(widget.selectedDate) || _pendingComplete;
    if (!was) {
      if (_pendingComplete) return;
      setState(() => _pendingComplete = true);
      _ctrl.forward(from: 0);
      await Future.delayed(const Duration(milliseconds: 350));
      if (!mounted) return;
      widget.onToggle();
      if (mounted) setState(() => _pendingComplete = false);
    } else {
      widget.onToggle();
    }
  }

  @override
  Widget build(BuildContext context) {
    final h = widget.habit;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final isFuture = widget.selectedDate.isAfter(today);
    final done = h.isCompletedOnDate(widget.selectedDate) || _pendingComplete;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: _pendingComplete ? 0.75 : 1.0,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: widget.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: widget.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: widget.onOpen,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: h.category.color.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(h.iconData, color: h.category.color),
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
                          color: done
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
                if (isFuture)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: widget.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: widget.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.schedule,
                          size: 13,
                          color: widget.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Scheduled',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: widget.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  )
                else ...[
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
                  GestureDetector(
                    onTap: widget.isToday ? _tap : null,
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
                          color: done ? widget.accent : Colors.transparent,
                          border: Border.all(
                            color: done ? widget.accent : widget.border,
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChipOpt {
  final String label;
  final RoutinePlacement? value;
  const _ChipOpt(this.label, this.value);
}
