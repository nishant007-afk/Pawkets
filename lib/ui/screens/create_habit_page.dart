import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/game_theme.dart';
import '../../models/habit.dart';
import '../../providers/app_providers.dart';

class CreateHabitPage extends ConsumerStatefulWidget {
  final HabitFrequency initialFrequency;
  final Habit? habitToEdit;
  const CreateHabitPage({
    super.key,
    this.initialFrequency = HabitFrequency.daily,
    this.habitToEdit,
  });

  @override
  ConsumerState<CreateHabitPage> createState() => _CreateHabitPageState();
}

class _CreateHabitPageState extends ConsumerState<CreateHabitPage> {
  late final TextEditingController _name;
  late final TextEditingController _desc;
  late HabitFrequency _frequency;
  RoutinePlacement _placement = RoutinePlacement.anytime;
  late String _categoryId;
  late int _iconCode;
  int _target = 1;
  int _xp = 30;
  bool _reminder = false;
  TimeOfDay _time = const TimeOfDay(hour: 20, minute: 0);
  bool _changed = false;
  bool _showIconPicker = false;
  bool _userSetCategory = false;

  final _categories = const [
    ('health', 'Health', Icons.favorite_border),
    ('focus', 'Focus', Icons.center_focus_strong_outlined),
    ('fitness', 'Fitness', Icons.fitness_center),
    ('mindfulness', 'Mindfulness', Icons.self_improvement),
    ('learning', 'Learning', Icons.school_outlined),
    ('custom', 'Custom', Icons.tune),
  ];
  final _icons = const [
    Icons.water_drop_outlined,
    Icons.menu_book_outlined,
    Icons.directions_run_outlined,
    Icons.self_improvement,
    Icons.bedtime_outlined,
    Icons.local_florist_outlined,
    Icons.fitness_center,
    Icons.edit_note_outlined,
    Icons.wb_sunny_outlined,
    Icons.check_circle_outline,
    Icons.coffee_outlined,
    Icons.music_note_outlined,
  ];

  @override
  void initState() {
    super.initState();
    final h = widget.habitToEdit;
    _name = TextEditingController(text: h?.title ?? '');
    _desc = TextEditingController(text: h?.description ?? '');
    _frequency = h?.frequency ?? widget.initialFrequency;
    _placement = h?.routinePlacement ?? RoutinePlacement.anytime;
    _categoryId = h?.category.id ?? 'health';
    _iconCode = h?.iconCodePoint ?? Icons.favorite_border.codePoint;
    _target = h?.dailyTarget ?? 1;
    _xp = h?.xpReward ?? 30;
    _reminder = h?.reminderEnabled ?? false;
    final rt = h?.reminderTime ?? '20:00';
    final parts = rt.split(':');
    _time = TimeOfDay(
      hour: int.tryParse(parts[0]) ?? 20,
      minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
    );
    _name.addListener(_onChanged);
    _desc.addListener(_onChanged);
  }

  void _onChanged() {
    _autoSuggestFromText();
    if (widget.habitToEdit != null && !_changed)
      setState(() => _changed = true);
    else
      setState(() {});
  }

  void _autoSuggestFromText() {
    if (widget.habitToEdit != null) return; // don't override edits unexpectedly
    final text = '${_name.text} ${_desc.text}'.toLowerCase();
    String? cat;
    int? icon;
    if (RegExp(r'water|drink|hydrat|tea').hasMatch(text)) {
      cat = 'health';
      icon = Icons.water_drop_outlined.codePoint;
    } else if (RegExp(
      r'walk|run|jog|gym|workout|exercise|push.?up|stretch|fitness|yoga',
    ).hasMatch(text)) {
      cat = 'fitness';
      icon = Icons.directions_run_outlined.codePoint;
    } else if (RegExp(r'read|book|study|learn|course|class|homework')
        .hasMatch(text)) {
      cat = 'learning';
      icon = Icons.menu_book_outlined.codePoint;
    } else if (RegExp(r'meditat|breath|mindful|calm|pray|gratitude|journal')
        .hasMatch(text)) {
      cat = 'mindfulness';
      icon = Icons.self_improvement.codePoint;
    } else if (RegExp(r'focus|deep work|plan|write|code|work').hasMatch(text)) {
      cat = 'focus';
      icon = Icons.center_focus_strong_outlined.codePoint;
    } else if (RegExp(r'sleep|bed|rest').hasMatch(text)) {
      cat = 'health';
      icon = Icons.bedtime_outlined.codePoint;
    }
    if (cat != null && !_userSetCategory) {
      _categoryId = cat;
      if (icon != null) _iconCode = icon;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    super.dispose();
  }

  String _timeStr() =>
      '${_time.hour.toString().padLeft(2, '0')}:${_time.minute.toString().padLeft(2, '0')}';
  bool get _canSave =>
      _name.text.trim().isNotEmpty && (widget.habitToEdit == null || _changed);

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked != null)
      setState(() {
        _time = picked;
        _changed = true;
      });
  }

  void _setCategory(String id) {
    final meta = _categories.firstWhere(
      (c) => c.$1 == id,
      orElse: () => _categories.first,
    );
    setState(() {
      _categoryId = id;
      _iconCode = meta.$3.codePoint;
      _changed = true;
      _userSetCategory = true;
    });
  }

  void _save() {
    if (!_canSave) return;
    final categories = ref.read(categoriesProvider);
    final catMeta = _categories.firstWhere(
      (c) => c.$1 == _categoryId,
      orElse: () => _categories.first,
    );
    final cat = categories.firstWhere(
      (c) =>
          c.id == catMeta.$1 ||
          c.name.toLowerCase() == catMeta.$2.toLowerCase(),
      orElse: () => categories.first,
    );
    final edit = widget.habitToEdit;
    if (edit != null) {
      ref
          .read(habitsProvider.notifier)
          .updateHabit(
            id: edit.id,
            title: _name.text.trim(),
            description: _desc.text.trim(),
            category: cat,
            frequency: _frequency,
            routinePlacement: _placement,
            iconCodePoint: _iconCode,
            dailyTarget: _target,
            reminderEnabled: _reminder,
            reminderTime: _timeStr(),
            xpReward: _xp,
          );
    } else {
      ref
          .read(habitsProvider.notifier)
          .addHabit(
            title: _name.text.trim(),
            description: _desc.text.trim(),
            category: cat,
            frequency: _frequency,
            routinePlacement: _placement,
            iconCodePoint: _iconCode,
            dailyTarget: _target,
            reminderEnabled: _reminder,
            reminderTime: _timeStr(),
            xpReward: _xp,
          );
    }
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: const Duration(milliseconds: 2200),
        content: Text(edit != null ? 'Saved' : 'Added'),
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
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
    final elevated = isDark
        ? GameTheme.darkSurfaceElevated
        : GameTheme.lightSurfaceElevated;
    final border = isDark
        ? GameTheme.darkSurfaceBorder
        : GameTheme.lightSurfaceBorder;
    final accent = isDark ? GameTheme.primary : GameTheme.lightPrimary;
    final isEdit = widget.habitToEdit != null;
    final currentCat = _categories.firstWhere(
      (c) => c.$1 == _categoryId,
      orElse: () => _categories.first,
    );

    OutlineInputBorder inputBorder([Color? c]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: c ?? border),
    );
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          isEdit ? 'Edit habit' : 'New habit',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: textPrimary,
          ),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          8,
          16,
          24 + MediaQuery.of(context).viewPadding.bottom,
        ),
        children: [
          _card(
            surface,
            border,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _name,
                  maxLength: 80,
                  onChanged: (_) => setState(() => _changed = true),
                  decoration: InputDecoration(
                    labelText: 'Name',
                    hintText: 'Drink water',
                    floatingLabelBehavior: FloatingLabelBehavior.auto,
                    border: inputBorder(),
                    enabledBorder: inputBorder(),
                    focusedBorder: inputBorder(accent),
                    counterText: '${_name.text.length}/80',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _desc,
                  maxLength: 200,
                  maxLines: 3,
                  onChanged: (_) => setState(() => _changed = true),
                  decoration: InputDecoration(
                    labelText: 'Note (optional)',
                    hintText: 'A short note, if you want',
                    alignLabelWithHint: true,
                    floatingLabelBehavior: FloatingLabelBehavior.auto,
                    border: inputBorder(),
                    enabledBorder: inputBorder(),
                    focusedBorder: inputBorder(accent),
                    counterText: '${_desc.text.length}/200',
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Category',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _categories.map((c) {
                    final sel = _categoryId == c.$1;
                    return ChoiceChip(
                      label: Text(c.$2),
                      avatar: Icon(
                        c.$3,
                        size: 16,
                        color: sel ? accent : textSecondary,
                      ),
                      selected: sel,
                      showCheckmark: false,
                      onSelected: (_) => _setCategory(c.$1),
                      selectedColor: accent.withValues(alpha: 0.16),
                      backgroundColor: elevated,
                      side: BorderSide(
                        color: sel ? accent : border,
                        width: sel ? 1.5 : 1,
                      ),
                      labelStyle: TextStyle(
                        color: sel ? accent : textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () =>
                      setState(() => _showIconPicker = !_showIconPicker),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: elevated,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: border),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            IconData(_iconCode, fontFamily: 'MaterialIcons'),
                            color: accent,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Icon · ${currentCat.$2}',
                            style: TextStyle(
                              color: textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          _showIconPicker ? 'Hide' : 'Change icon',
                          style: TextStyle(
                            color: accent,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                        Icon(
                          _showIconPicker
                              ? Icons.expand_less
                              : Icons.expand_more,
                          color: accent,
                        ),
                      ],
                    ),
                  ),
                ),
                AnimatedCrossFade(
                  duration: const Duration(milliseconds: 220),
                  crossFadeState: _showIconPicker
                      ? CrossFadeState.showSecond
                      : CrossFadeState.showFirst,
                  firstChild: const SizedBox.shrink(),
                  secondChild: Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _icons.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 6,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                          ),
                      itemBuilder: (_, i) {
                        final ic = _icons[i];
                        final sel = _iconCode == ic.codePoint;
                        return InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => setState(() {
                            _iconCode = ic.codePoint;
                            _changed = true;
                            _userSetCategory = true;
                          }),
                          child: Container(
                            decoration: BoxDecoration(
                              color: sel
                                  ? accent.withValues(alpha: 0.16)
                                  : elevated,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: sel ? accent : border),
                            ),
                            child: Icon(
                              ic,
                              color: sel ? accent : textSecondary,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _card(
            surface,
            border,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Schedule & Routine',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Frequency',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                _segRow(
                  ['Daily', 'Weekly', 'Monthly'],
                  [
                    HabitFrequency.daily,
                    HabitFrequency.weekly,
                    HabitFrequency.monthly,
                  ],
                  _frequency,
                  (v) {
                    setState(() {
                      _frequency = v;
                      _changed = true;
                    });
                  },
                  surface,
                  border,
                  textPrimary,
                  accent,
                ),
                const SizedBox(height: 12),
                Text(
                  'Time of day',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                _segRow(
                  ['Anytime', 'Morning', 'Afternoon', 'Evening'],
                  RoutinePlacement.values,
                  _placement,
                  (v) {
                    setState(() {
                      _placement = v;
                      _changed = true;
                    });
                  },
                  surface,
                  border,
                  textPrimary,
                  accent,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _card(
            surface,
            border,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Goal, Difficulty & Reminder',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Completions per day',
                        style: TextStyle(
                          color: textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    _stepper(
                      _target,
                      (v) => setState(() {
                        _target = v;
                        _changed = true;
                      }),
                      border,
                      textPrimary,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Difficulty',
                  style: TextStyle(
                    color: textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _diff('Easy', 15),
                    const SizedBox(width: 8),
                    _diff('Medium', 30),
                    const SizedBox(width: 8),
                    _diff('Hard', 50),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: elevated,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: border),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Daily reminder',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: textPrimary,
                                  ),
                                ),
                                Text(
                                  'Get a nudge at your chosen time',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: _reminder,
                            onChanged: (v) => setState(() {
                              _reminder = v;
                              _changed = true;
                            }),
                          ),
                        ],
                      ),
                      if (_reminder) ...[
                        const Divider(height: 18),
                        InkWell(
                          onTap: _pickTime,
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Time',
                                  style: TextStyle(
                                    color: textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Text(
                                _timeStr(),
                                style: TextStyle(
                                  color: accent,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton(
            onPressed: _canSave ? _save : null,
            child: Text(
              isEdit
                  ? (_changed ? 'Save changes' : 'No changes to save')
                  : 'Save habit',
            ),
          ),
          if (isEdit) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _archiveHabit,
                    icon: const Icon(Icons.archive_outlined),
                    label: const Text('Archive habit'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _deleteHabit,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: GameTheme.accentRuby,
                      side: const BorderSide(color: GameTheme.accentRuby),
                    ),
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Delete habit'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  void _archiveHabit() {
    final h = widget.habitToEdit;
    if (h == null) return;
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    ref.read(habitsProvider.notifier).toggleArchiveHabit(h.id);
    Navigator.pop(context);
  }

  Future<void> _deleteHabit() async {
    final h = widget.habitToEdit;
    if (h == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete habit?'),
        content: const Text('This habit and its history will be removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: GameTheme.accentRuby),
            ),
          ),
        ],
      ),
    );
    if (ok == true) {
      ScaffoldMessenger.of(context).removeCurrentSnackBar();
      ref.read(habitsProvider.notifier).deleteHabit(h.id);
      if (mounted) Navigator.pop(context);
    }
  }

  Widget _card(Color surface, Color border, {required Widget child}) =>
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border),
        ),
        child: child,
      );

  Widget _segRow<T>(
    List<String> labels,
    List<T> values,
    T selected,
    ValueChanged<T> onChanged,
    Color surface,
    Color border,
    Color textPrimary,
    Color accent,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
                    fontSize: 12.5,
                    fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                    color: sel ? textPrimary : GameTheme.textMuted,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _stepper(
    int v,
    ValueChanged<int> onChanged,
    Color border,
    Color textPrimary,
  ) => Row(
    children: [
      _miniBtn(Icons.remove, () => onChanged(v > 1 ? v - 1 : 1), border),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Text(
          '$v',
          style: TextStyle(fontWeight: FontWeight.w700, color: textPrimary),
        ),
      ),
      _miniBtn(Icons.add, () => onChanged(v + 1), border),
    ],
  );
  Widget _miniBtn(IconData ic, VoidCallback onTap, Color border) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(10),
    child: Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(ic, size: 18),
    ),
  );
  Widget _diff(String label, int xp) {
    final sel = _xp == xp;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final border = isDark
        ? GameTheme.darkSurfaceBorder
        : GameTheme.lightSurfaceBorder;
    final textPrimary = isDark
        ? GameTheme.darkTextPrimary
        : GameTheme.lightTextPrimary;
    final textSecondary = isDark
        ? GameTheme.darkTextSecondary
        : GameTheme.lightTextSecondary;
    final Color diffColor = xp <= 15
        ? const Color(0xFF58B37C)
        : (xp <= 30 ? const Color(0xFFE09F3E) : const Color(0xFFE25555));
    return Expanded(
      child: InkWell(
        onTap: () => setState(() {
          _xp = xp;
          _changed = true;
        }),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: sel ? diffColor.withValues(alpha: 0.16) : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: sel ? diffColor : border,
              width: sel ? 1.5 : 1,
            ),
          ),
          child: Column(
            children: [
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: sel ? diffColor : textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '+$xp XP',
                style: TextStyle(
                  fontSize: 12,
                  color: sel
                      ? diffColor.withValues(alpha: 0.95)
                      : textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
