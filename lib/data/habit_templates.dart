/// Pre-curated, scientifically proven habit bundles.
/// Each template is a bundle of 3-5 related habits that form a routine.
class HabitTemplate {
  final String id;
  final String name;
  final String description;
  final List<HabitTemplateItem> habits;

  const HabitTemplate({
    required this.id,
    required this.name,
    required this.description,
    required this.habits,
  });
}

class HabitTemplateItem {
  final String title;
  final String category;
  final int difficulty; // 1-5

  const HabitTemplateItem({
    required this.title,
    required this.category,
    this.difficulty = 1,
  });
}

class HabitTemplates {
  HabitTemplates._();

  static const List<HabitTemplate> templates = [
    HabitTemplate(
      id: 'atomic_morning',
      name: 'Atomic Morning',
      description: 'Start your day with intention. 5 small wins before 9am.',
      habits: [
        HabitTemplateItem(
          title: 'Drink a glass of water',
          category: 'health',
          difficulty: 1,
        ),
        HabitTemplateItem(
          title: '5 minute stretch',
          category: 'health',
          difficulty: 1,
        ),
        HabitTemplateItem(
          title: 'Write 3 gratitudes',
          category: 'mindfulness',
          difficulty: 1,
        ),
        HabitTemplateItem(
          title: 'Review daily priorities',
          category: 'productivity',
          difficulty: 2,
        ),
        HabitTemplateItem(
          title: '10 minute walk',
          category: 'health',
          difficulty: 2,
        ),
      ],
    ),
    HabitTemplate(
      id: 'deep_focus',
      name: 'Deep Focus Protocol',
      description: 'Train your attention. Build unbreakable concentration.',
      habits: [
        HabitTemplateItem(
          title: '25 min focused work',
          category: 'productivity',
          difficulty: 3,
        ),
        HabitTemplateItem(
          title: '5 min break walk',
          category: 'health',
          difficulty: 1,
        ),
        HabitTemplateItem(
          title: 'No phone for 1 hour',
          category: 'productivity',
          difficulty: 4,
        ),
        HabitTemplateItem(
          title: 'Read 10 pages',
          category: 'learning',
          difficulty: 2,
        ),
      ],
    ),
    HabitTemplate(
      id: 'sleep_sanctuary',
      name: 'Sleep Haven',
      description: 'Wind down naturally. Wake up refreshed.',
      habits: [
        HabitTemplateItem(
          title: 'No screens after 9pm',
          category: 'health',
          difficulty: 4,
        ),
        HabitTemplateItem(
          title: '5 min journaling',
          category: 'mindfulness',
          difficulty: 1,
        ),
        HabitTemplateItem(
          title: 'Dim lights at 8:30pm',
          category: 'health',
          difficulty: 2,
        ),
        HabitTemplateItem(
          title: 'Read before bed',
          category: 'learning',
          difficulty: 2,
        ),
        HabitTemplateItem(
          title: 'Lights out by 10pm',
          category: 'health',
          difficulty: 3,
        ),
      ],
    ),
    HabitTemplate(
      id: 'energy_boost',
      name: 'Energy Boost',
      description: 'Natural vitality without caffeine crashes.',
      habits: [
        HabitTemplateItem(
          title: '10 min morning walk',
          category: 'health',
          difficulty: 2,
        ),
        HabitTemplateItem(
          title: 'Drink 2L water',
          category: 'health',
          difficulty: 2,
        ),
        HabitTemplateItem(
          title: 'Eat a protein breakfast',
          category: 'health',
          difficulty: 2,
        ),
        HabitTemplateItem(
          title: '5 min afternoon stretch',
          category: 'health',
          difficulty: 1,
        ),
        HabitTemplateItem(
          title: 'No sugar after lunch',
          category: 'health',
          difficulty: 3,
        ),
      ],
    ),
    HabitTemplate(
      id: 'mindful_evening',
      name: 'Mindful Evening',
      description: 'End your day with clarity and calm.',
      habits: [
        HabitTemplateItem(
          title: 'Review tomorrow plan',
          category: 'productivity',
          difficulty: 1,
        ),
        HabitTemplateItem(
          title: '5 min breathing exercise',
          category: 'mindfulness',
          difficulty: 1,
        ),
        HabitTemplateItem(
          title: 'Write 1 win from today',
          category: 'mindfulness',
          difficulty: 1,
        ),
        HabitTemplateItem(
          title: 'Prepare clothes for tomorrow',
          category: 'productivity',
          difficulty: 1,
        ),
      ],
    ),
  ];
}
