import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/game_theme.dart';
import '../../models/habit.dart';
import '../../providers/app_providers.dart';

class CreateHabitPage extends ConsumerStatefulWidget {
  final HabitFrequency initialFrequency;
  final Habit? habitToEdit;
  const CreateHabitPage({super.key, this.initialFrequency = HabitFrequency.daily, this.habitToEdit});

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

  final _suggestions = const ['Drink 2L water daily','Morning meditation 10m','Read 10 pages','Evening walk 20m','Journal 5 minutes','Stretch for 10m'];
  final _categories = const [
    ('health','Health',Icons.favorite_border),
    ('focus','Focus',Icons.center_focus_strong_outlined),
    ('fitness','Fitness',Icons.fitness_center),
    ('mindfulness','Mindfulness',Icons.self_improvement),
    ('learning','Learning',Icons.school_outlined),
    ('custom','Custom',Icons.tune),
  ];
  final _icons = const [
    Icons.water_drop_outlined, Icons.menu_book_outlined, Icons.directions_run_outlined, Icons.self_improvement, Icons.bedtime_outlined, Icons.local_florist_outlined,
    Icons.fitness_center, Icons.edit_note_outlined, Icons.wb_sunny_outlined, Icons.check_circle_outline, Icons.coffee_outlined, Icons.music_note_outlined,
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
    _iconCode = h?.iconCodePoint ?? Icons.water_drop_outlined.codePoint;
    _target = h?.dailyTarget ?? 1;
    _xp = h?.xpReward ?? 30;
    _reminder = h?.reminderEnabled ?? false;
    final rt = h?.reminderTime ?? '20:00';
    final parts = rt.split(':');
    _time = TimeOfDay(hour: int.tryParse(parts[0]) ?? 20, minute: int.tryParse(parts.elementAt(1)) ?? 0);
    _name.addListener(_mark); _desc.addListener(_mark);
  }
  void _mark(){ if (!_changed && widget.habitToEdit!=null) setState(()=>_changed=true); else setState((){}); }
  @override
  void dispose(){ _name.dispose(); _desc.dispose(); super.dispose(); }

  String _timeStr() => '${_time.hour.toString().padLeft(2,'0')}:${_time.minute.toString().padLeft(2,'0')}';
  bool get _canSave => _name.text.trim().isNotEmpty && (widget.habitToEdit == null || _changed);

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time, builder: (ctx, child)=>MediaQuery(data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true), child: child!));
    if (picked != null) setState(() { _time = picked; _changed = true; });
  }

  void _save() {
    if (!_canSave) return;
    final categories = ref.read(categoriesProvider);
    final catMeta = _categories.firstWhere((c)=>c.$1==_categoryId, orElse: ()=>_categories.first);
    final cat = categories.firstWhere((c)=>c.id==catMeta.$1 || c.name.toLowerCase()==catMeta.$2.toLowerCase(), orElse: ()=>categories.first);
    final edit = widget.habitToEdit;
    if (edit != null) {
      ref.read(habitsProvider.notifier).updateHabit(
        id: edit.id, title: _name.text.trim(), description: _desc.text.trim(), category: cat, frequency: _frequency,
        routinePlacement: _placement, iconCodePoint: _iconCode, dailyTarget: _target, reminderEnabled: _reminder, reminderTime: _timeStr(), xpReward: _xp,
      );
    } else {
      ref.read(habitsProvider.notifier).addHabit(
        title: _name.text.trim(), description: _desc.text.trim(), category: cat, frequency: _frequency,
        routinePlacement: _placement, iconCodePoint: _iconCode, dailyTarget: _target, reminderEnabled: _reminder, reminderTime: _timeStr(), xpReward: _xp,
      );
    }
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(edit!=null ? 'Habit saved' : 'Habit created')));
    Navigator.pop(context);
  }

  void _delete() {
    final h = widget.habitToEdit; if (h==null) return;
    ref.read(habitsProvider.notifier).deleteHabit(h.id);
    Navigator.pop(context);
  }
  void _archive() {
    final h = widget.habitToEdit; if (h==null) return;
    ref.read(habitsProvider.notifier).toggleArchiveHabit(h.id);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? GameTheme.darkTextPrimary : GameTheme.lightTextPrimary;
    final textSecondary = isDark ? GameTheme.darkTextSecondary : GameTheme.lightTextSecondary;
    final surface = isDark ? GameTheme.darkSurfaceCard : GameTheme.lightSurfaceCard;
    final elevated = isDark ? GameTheme.darkSurfaceElevated : GameTheme.lightSurfaceElevated;
    final border = isDark ? GameTheme.darkSurfaceBorder : GameTheme.lightSurfaceBorder;
    final accent = isDark ? GameTheme.primary : GameTheme.lightPrimary;
    final isEdit = widget.habitToEdit != null;

    return Scaffold(
      appBar: AppBar(leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: ()=>Navigator.pop(context)), title: Text(isEdit ? 'Edit habit' : 'New habit', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: textPrimary))),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + MediaQuery.of(context).viewPadding.bottom),
        children: [
          if (!isEdit) ...[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.zero,
              child: Row(children: _suggestions.map((s)=>Padding(padding: const EdgeInsets.only(right: 8), child: ActionChip(label: Text(s), onPressed: (){ _name.text = s; _name.selection = TextSelection.collapsed(offset: s.length); setState(()=>_changed=true); }, backgroundColor: elevated, side: BorderSide(color: border), labelStyle: TextStyle(color: textPrimary, fontSize: 12)))) .toList()),
            ),
            const SizedBox(height: 14),
          ],
          _label('Habit name', textSecondary),
          TextField(controller: _name, maxLength: 80, decoration: const InputDecoration(hintText: 'e.g. Hydration', counterText: ''), onChanged: (_)=>setState(()=>_changed=true)),
          Align(alignment: Alignment.centerRight, child: Text('${_name.text.length}/80', style: TextStyle(fontSize: 11, color: textSecondary))),
          const SizedBox(height: 10),
          _label('Description (optional)', textSecondary),
          TextField(controller: _desc, maxLength: 200, maxLines: 3, decoration: const InputDecoration(hintText: 'Why does this habit matter to you?'), onChanged: (_)=>setState(()=>_changed=true)),
          Align(alignment: Alignment.centerRight, child: Text('${_desc.text.length}/200', style: TextStyle(fontSize: 11, color: textSecondary))),
          const SizedBox(height: 12),
          _section('Schedule', textSecondary),
          _segRow(['Daily','Weekly','Monthly'], [HabitFrequency.daily,HabitFrequency.weekly,HabitFrequency.monthly], _frequency, (v){ setState((){_frequency=v; _changed=true;}); }, surface, border, textPrimary, accent),
          const SizedBox(height: 12),
          _section('Routine placement', textSecondary),
          _segRow(['Anytime','Morning','Afternoon','Evening'], RoutinePlacement.values, _placement, (v){ setState((){_placement=v; _changed=true;}); }, surface, border, textPrimary, accent),
          const SizedBox(height: 14),
          _section('Category', textSecondary),
          Wrap(spacing: 8, runSpacing: 8, children: _categories.map((c){ final sel=_categoryId==c.$1; return ChoiceChip(avatar: Icon(c.$3, size: 16, color: sel?accent:textSecondary), label: Text(c.$2), selected: sel, onSelected: (_){ setState((){_categoryId=c.$1; _changed=true;}); }, selectedColor: accent.withValues(alpha: 0.16), side: BorderSide(color: sel?accent:border), backgroundColor: surface, labelStyle: TextStyle(color: sel?accent:textPrimary, fontWeight: FontWeight.w600)); }).toList()),
          const SizedBox(height: 14),
          _section('Icon', textSecondary),
          GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: _icons.length, gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 6, crossAxisSpacing: 8, mainAxisSpacing: 8), itemBuilder: (_,i){ final ic=_icons[i]; final sel=_iconCode==ic.codePoint; return InkWell(borderRadius: BorderRadius.circular(12), onTap: ()=>setState((){_iconCode=ic.codePoint; _changed=true;}), child: Container(decoration: BoxDecoration(color: sel?accent.withValues(alpha:0.16):elevated, borderRadius: BorderRadius.circular(12), border: Border.all(color: sel?accent:border)), child: Icon(ic, color: sel?accent:textSecondary))); }),
          const SizedBox(height: 14),
          Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: border)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _section('Goal & reward', textSecondary),
            Row(children: [Expanded(child: Text('Completions per day', style: TextStyle(color: textPrimary, fontWeight: FontWeight.w600))), _stepper(_target, (v)=>setState((){_target=v; _changed=true;}), border, textPrimary),]),
            const SizedBox(height: 12),
            Text('Difficulty', style: TextStyle(color: textSecondary, fontSize: 12, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Row(children: [ _diff('Easy',15), const SizedBox(width: 8), _diff('Medium',30), const SizedBox(width: 8), _diff('Hard',50) ]),
          ])),
          const SizedBox(height: 12),
          Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: border)), child: Column(children: [
            Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[Text('Reminder', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: textPrimary)), Text('Enable reminder', style: TextStyle(fontSize: 12, color: textSecondary))])), Switch(value: _reminder, onChanged: (v)=>setState((){_reminder=v; _changed=true;}))]),
            const Divider(height: 18),
            InkWell(onTap: _pickTime, child: Row(children:[Expanded(child: Text('Time', style: TextStyle(color: textPrimary, fontWeight: FontWeight.w600))), Text(_timeStr(), style: TextStyle(color: accent, fontWeight: FontWeight.w700))])),
          ])),
          const SizedBox(height: 18),
          ElevatedButton(onPressed: _canSave ? _save : null, child: Text(isEdit ? (_changed ? 'Save changes' : 'No changes to save') : 'Save habit')),
          if (isEdit) ...[
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: OutlinedButton(onPressed: _archive, child: const Text('Archive'))),
              const SizedBox(width: 10),
              Expanded(child: OutlinedButton(onPressed: _delete, style: OutlinedButton.styleFrom(foregroundColor: GameTheme.accentRuby, side: const BorderSide(color: GameTheme.accentRubyBorder), backgroundColor: isDark ? GameTheme.accentRubyTint : const Color(0xFFF8E8E8)), child: const Text('Delete'))),
            ]),
          ],
        ],
      ),
    );
  }

  Widget _label(String t, Color c)=>Padding(padding: const EdgeInsets.only(bottom:6), child: Text(t, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c)));
  Widget _section(String t, Color c)=>Padding(padding: const EdgeInsets.only(bottom:8), child: Text(t, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c)));
  Widget _segRow<T>(List<String> labels, List<T> values, T selected, ValueChanged<T> onChanged, Color surface, Color border, Color textPrimary, Color accent){
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(padding: const EdgeInsets.all(4), decoration: BoxDecoration(color: isDark?GameTheme.darkSurfaceElevated:GameTheme.lightSurfaceElevated, borderRadius: BorderRadius.circular(14), border: Border.all(color: border)), child: Row(children: List.generate(labels.length,(i){ final sel=values[i]==selected; return Expanded(child: InkWell(borderRadius: BorderRadius.circular(10), onTap: ()=>onChanged(values[i]), child: Container(padding: const EdgeInsets.symmetric(vertical: 10), alignment: Alignment.center, decoration: BoxDecoration(color: sel?surface:Colors.transparent, borderRadius: BorderRadius.circular(10)), child: Text(labels[i], style: TextStyle(fontSize: 12.5, fontWeight: sel?FontWeight.w700:FontWeight.w500, color: sel?textPrimary:GameTheme.textMuted))))); })));
  }
  Widget _stepper(int v, ValueChanged<int> onChanged, Color border, Color textPrimary)=>Row(children:[_miniBtn(Icons.remove, ()=>onChanged(v>1?v-1:1), border), Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text('$v', style: TextStyle(fontWeight: FontWeight.w700, color: textPrimary))), _miniBtn(Icons.add, ()=>onChanged(v+1), border)]);
  Widget _miniBtn(IconData ic, VoidCallback onTap, Color border)=>InkWell(onTap: onTap, borderRadius: BorderRadius.circular(10), child: Container(width: 34, height: 34, decoration: BoxDecoration(border: Border.all(color: border), borderRadius: BorderRadius.circular(10)), child: Icon(ic, size: 18)));
  Widget _diff(String label, int xp){
    final sel=_xp==xp; final isDark=Theme.of(context).brightness==Brightness.dark; final border=isDark?GameTheme.darkSurfaceBorder:GameTheme.lightSurfaceBorder; final accent=isDark?GameTheme.primary:GameTheme.lightPrimary;
    return Expanded(child: InkWell(onTap: ()=>setState((){_xp=xp; _changed=true;}), borderRadius: BorderRadius.circular(14), child: Container(padding: const EdgeInsets.symmetric(vertical: 12), decoration: BoxDecoration(color: sel?accent.withValues(alpha:0.14):Colors.transparent, borderRadius: BorderRadius.circular(14), border: Border.all(color: sel?accent:border)), child: Column(children:[Text(label, style: TextStyle(fontWeight: FontWeight.w700, color: sel?accent:(isDark?GameTheme.darkTextPrimary:GameTheme.lightTextPrimary))), const SizedBox(height: 2), Text('+$xp XP', style: TextStyle(fontSize: 12, color: isDark?GameTheme.darkTextSecondary:GameTheme.lightTextSecondary))]))));
  }
}
