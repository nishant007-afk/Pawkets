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

class DashboardScreen extends ConsumerStatefulWidget {
  final VoidCallback onNavigateToHabits;
  const DashboardScreen({super.key, required this.onNavigateToHabits});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  bool _showCompleted = true;
  bool _showYum = false;

  void _completeHabit(Habit habit) {
    if (habit.isCompletedToday) {
      ref.read(habitsProvider.notifier).toggleHabit(habit.id);
      return;
    }
    ref.read(habitsProvider.notifier).toggleHabit(habit.id, commitLevelUpImmediately: true);
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Habit completed (+${habit.xpReward} XP)'),
        action: SnackBarAction(
          label: 'UNDO',
          onPressed: () => ref.read(habitsProvider.notifier).toggleHabit(habit.id),
        ),
      ),
    );
  }

  Future<void> _feedPet() async {
    final pet = ref.read(petProvider);
    if (pet.availableFoodXp <= 0) return;
    final amount = pet.availableFoodXp >= 30 ? 30 : pet.availableFoodXp;
    final event = ref.read(petProvider.notifier).feedPet(amount, commitImmediately: true);
    setState(() => _showYum = true);
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (mounted) setState(() => _showYum = false);
    });
    if (event != null && mounted) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${pet.name} leveled up!')));
    }
  }

  void _openHabitActions(Habit habit) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? GameTheme.darkSurfaceCard : GameTheme.lightSurfaceCard;
    final border = isDark ? GameTheme.darkSurfaceBorder : GameTheme.lightSurfaceBorder;
    final textPrimary = isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary;
    final textSecondary = isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary;
    showModalBottomSheet(
      context: context,
      backgroundColor: surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(4))),
            const SizedBox(height: 14),
            Row(children: [
              Container(width: 44, height: 44, decoration: BoxDecoration(color: habit.category.color.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(12)), child: Icon(habit.iconData, color: habit.category.color)),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(habit.title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: textPrimary)),
                Text('${habit.category.name} · ${habit.routinePlacement.label} · +${habit.xpReward} XP', style: TextStyle(fontSize: 12, color: textSecondary)),
              ])),
            ]),
            const SizedBox(height: 16),
            SizedBox(height: 50, width: double.infinity, child: ElevatedButton.icon(onPressed: () { Navigator.pop(ctx); Navigator.push(context, AppPageRoute(page: CreateHabitPage(habitToEdit: habit))); }, icon: const Icon(Icons.edit_outlined, size: 18), label: const Text('Edit habit'))),
            const SizedBox(height: 10),
            SizedBox(height: 50, width: double.infinity, child: OutlinedButton.icon(onPressed: () { ref.read(habitsProvider.notifier).toggleArchiveHabit(habit.id); Navigator.pop(ctx); }, style: OutlinedButton.styleFrom(backgroundColor: isDark ? const Color(0xFF151F1A) : const Color(0xFFEFECE4)), icon: const Icon(Icons.archive_outlined), label: const Text('Archive habit'))),
            const SizedBox(height: 10),
            SizedBox(height: 50, width: double.infinity, child: OutlinedButton.icon(onPressed: () { ref.read(habitsProvider.notifier).deleteHabit(habit.id); Navigator.pop(ctx); }, style: OutlinedButton.styleFrom(backgroundColor: isDark ? const Color(0xFF2C1A1B) : const Color(0xFFF8E8E8), side: const BorderSide(color: Color(0xFF6E2B2B)), foregroundColor: GameTheme.accentRuby), icon: const Icon(Icons.delete_outline), label: const Text('Delete habit'))),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pet = ref.watch(petProvider);
    final habits = ref.watch(habitsProvider).where((h) => !h.isArchived).toList();
    final dailyHabits = habits.where((h) => h.frequency == HabitFrequency.daily).toList();
    final completedToday = dailyHabits.where((h) => h.isCompletedToday).length;
    final total = dailyHabits.length;
    final streak = habits.fold<int>(0, (p, h) => h.currentStreak > p ? h.currentStreak : p);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary;
    final textSecondary = isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary;
    final surface = isDark ? GameTheme.darkSurfaceCard : GameTheme.lightSurfaceCard;
    final border = isDark ? GameTheme.darkSurfaceBorder : GameTheme.lightSurfaceBorder;
    final scaffold = isDark ? GameTheme.darkBackground : GameTheme.lightBackground;

    String petQuote;
    if (_showYum) {
      petQuote = '"Warm and content."';
    } else if (pet.availableFoodXp > 0) {
      petQuote = '"Treats stored. Ready when you are."';
    } else {
      petQuote = '"Complete a habit to earn treats."';
    }

    final active = dailyHabits.where((h) => !h.isCompletedToday).toList();
    final done = dailyHabits.where((h) => h.isCompletedToday).toList();

    List<Widget> buildGroup(RoutinePlacement placement, List<Habit> items) {
      final group = items.where((h) => h.routinePlacement == placement).toList();
      if (group.isEmpty) return [];
      final doneCount = group.where((h) => h.isCompletedToday).length;
      return [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
          child: Row(children: [
            Icon(placement.icon, size: 16, color: textSecondary),
            const SizedBox(width: 6),
            Text(placement.label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: textPrimary)),
            const Spacer(),
            Text('$doneCount/${group.length}', style: TextStyle(fontSize: 12, color: textSecondary, fontWeight: FontWeight.w600)),
          ]),
        ),
        ...group.map((h) => _habitCard(h, isDark, textPrimary, textSecondary, surface, border)),
      ];
    }

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Stack(children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 72, 16, 100),
            children: [
              _habitatCard(pet, isDark, textPrimary, textSecondary, surface, border, petQuote),
              const SizedBox(height: 12),
              _dailyProgressCard(completedToday, total, isDark, textPrimary, textSecondary, surface, border),
              const SizedBox(height: 4),
              ...RoutinePlacement.values.expand((p) => buildGroup(p, active)),
              if (done.isNotEmpty) ...[
                const SizedBox(height: 8),
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => setState(() => _showCompleted = !_showCompleted),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
                    child: Row(children: [
                      Icon(_showCompleted ? Icons.expand_less : Icons.expand_more, color: textSecondary),
                      const SizedBox(width: 4),
                      Text('Completed today (${done.length})', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textSecondary)),
                    ]),
                  ),
                ),
                if (_showCompleted) ...done.map((h) => Opacity(opacity: 0.72, child: _habitCard(h, isDark, textPrimary, textSecondary, surface, border, completedStyle: true))),
              ],
              if (dailyHabits.isEmpty)
                Container(
                  margin: const EdgeInsets.only(top: 20),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: border)),
                  child: Column(children: [
                    Text('No habits yet', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: textPrimary)),
                    const SizedBox(height: 8),
                    Text('Choose starter habits or create your first routine.', style: TextStyle(color: textSecondary)),
                    const SizedBox(height: 12),
                    ElevatedButton(onPressed: widget.onNavigateToHabits, child: const Text('Go to Routines')),
                  ]),
                ),
            ],
          ),
          Positioned(
            left: 0, right: 0, top: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              decoration: BoxDecoration(
                color: scaffold,
                border: Border(bottom: BorderSide(color: border.withValues(alpha: 0.4))),
              ),
              child: Row(children: [
                Expanded(child: Text(DateFormat('EEEE, MMM d').format(DateTime.now()), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textSecondary))),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(color: isDark ? GameTheme.accentGoldTint : const Color(0xFFF4E8D2), borderRadius: BorderRadius.circular(20)),
                  child: Row(children: [const Text('🔥', style: TextStyle(fontSize: 12)), const SizedBox(width: 4), Text('$streak', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: GameTheme.accentGold))]),
                ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _habitatCard(Pet pet, bool isDark, Color textPrimary, Color textSecondary, Color surface, Color border, String petQuote) {
    final progressPct = (pet.progressToNextLevel * 100).round();
    final canFeed = pet.availableFoodXp > 0;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: border)),
      child: Column(children: [
        Row(children: [
          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(color: isDark ? const Color(0xFF1E3528) : const Color(0xFFDDE7E0), borderRadius: BorderRadius.circular(20)), child: Text('🌿 Sunlit meadow', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: isDark ? GameTheme.accentMintText : GameTheme.lightPrimary))),
          const Spacer(),
          InkWell(borderRadius: BorderRadius.circular(20), onTap: () => Navigator.push(context, AppPageRoute(page: const PetSanctuaryScreen())), child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), child: Text('Pet Garden →', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: textSecondary)))),
        ]),
        const SizedBox(height: 8),
        Stack(alignment: Alignment.center, children: [
          SizedBox(width: 200, height: 200, child: PetCanvas(pet: pet, size: 200)),
          Positioned(bottom: 8, child: Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: isDark ? GameTheme.darkBackground : Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: border)), child: Text('$progressPct%', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: textPrimary)))),
          if (_showYum) Positioned(top: 18, child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: GameTheme.accentMintFill, borderRadius: BorderRadius.circular(20)), child: const Text('💚 Yum! +XP', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: GameTheme.accentMintText)))),
        ]),
        const SizedBox(height: 4),
        Text('${pet.name} · Level ${pet.level}', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: textPrimary)),
        const SizedBox(height: 2),
        Text('${pet.petStage.title} · ${pet.currentXp} / ${pet.requiredXpForNextLevel} XP', style: TextStyle(fontSize: 13, color: textSecondary)),
        const SizedBox(height: 6),
        Text(petQuote, textAlign: TextAlign.center, style: TextStyle(fontSize: 13, fontStyle: FontStyle.italic, color: textSecondary)),
        const SizedBox(height: 12),
        SizedBox(
          height: 54,
          width: double.infinity,
          child: ElevatedButton(
            onPressed: canFeed ? _feedPet : null,
            style: ElevatedButton.styleFrom(backgroundColor: canFeed ? (isDark ? GameTheme.primary : GameTheme.lightPrimary) : (isDark ? const Color(0xFF25302B) : const Color(0xFFE5E7E2)), foregroundColor: canFeed ? (isDark ? const Color(0xFF0E1511) : Colors.white) : textSecondary),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(canFeed ? Icons.restaurant_rounded : Icons.no_meals_outlined, size: 18),
              const SizedBox(width: 8),
              Text(canFeed ? 'Feed ${pet.name} (+30 XP)' : 'No treats yet'),
              if (canFeed) ...[
                const SizedBox(width: 10),
                Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(12)), child: const Text('READY', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800))),
              ],
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _dailyProgressCard(int done, int total, bool isDark, Color textPrimary, Color textSecondary, Color surface, Color border) {
    final remaining = (total - done).clamp(0, 999);
    final earned = done * 30;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Text('Daily progress', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: textPrimary)), const Spacer(), Text('$done of $total', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: textPrimary))]),
        const SizedBox(height: 10),
        Row(children: List.generate(total <= 0 ? 1 : total, (i) => Expanded(child: Container(height: 8, margin: EdgeInsets.only(right: i == (total <= 0 ? 0 : total - 1) ? 0 : 6), decoration: BoxDecoration(color: i < done ? (isDark ? GameTheme.primary : GameTheme.lightPrimary) : border, borderRadius: BorderRadius.circular(8)))))),
        const SizedBox(height: 8),
        Text(done == 0 ? '$remaining habits remaining' : '$remaining habits remaining · +$earned XP earned', style: TextStyle(fontSize: 12, color: textSecondary)),
      ]),
    );
  }

  Widget _habitCard(Habit h, bool isDark, Color textPrimary, Color textSecondary, Color surface, Color border, {bool completedStyle = false}) {
    final done = h.isCompletedToday;
    final iconBg = h.category.color.withValues(alpha: isDark ? 0.18 : 0.14);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: border)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _openHabitActions(h),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Container(width: 44, height: 44, decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(12)), child: Icon(h.iconData, color: h.category.color, size: 22)),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(h.title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: done || completedStyle ? textSecondary : textPrimary, decoration: done ? TextDecoration.lineThrough : null)),
              const SizedBox(height: 2),
              Text('${h.category.name} · ${h.routinePlacement.label}', style: TextStyle(fontSize: 12, color: textSecondary)),
            ])),
            Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5), decoration: BoxDecoration(color: isDark ? const Color(0xFF1E3528) : const Color(0xFFDDE7E0), borderRadius: BorderRadius.circular(12)), child: Text('+${h.xpReward} XP', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: isDark ? const Color(0xFF6FD095) : GameTheme.lightPrimary))),
            const SizedBox(width: 8),
            InkWell(
              onTap: () => _completeHabit(h),
              borderRadius: BorderRadius.circular(20),
              child: Container(width: 28, height: 28, decoration: BoxDecoration(shape: BoxShape.circle, color: done ? (isDark ? GameTheme.primary : GameTheme.lightPrimary) : Colors.transparent, border: Border.all(color: done ? (isDark ? GameTheme.primary : GameTheme.lightPrimary) : const Color(0xFF3A4D42), width: 1.5)), child: done ? Icon(Icons.check, size: 16, color: isDark ? const Color(0xFF0E1511) : Colors.white) : null),
            ),
          ]),
        ),
      ),
    );
  }
}
