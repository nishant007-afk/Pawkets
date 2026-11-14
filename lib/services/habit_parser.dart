/// Natural language habit parser.
/// Parses strings like "Drink 2L water every day at 8am"
/// into structured habit data.
class HabitParserResult {
  final String title;
  final String? frequency;
  final String? time;
  final String? category;

  const HabitParserResult({
    required this.title,
    this.frequency,
    this.time,
    this.category,
  });
}

class HabitParser {
  HabitParser._();

  static final _timeRegex = RegExp(
    r'(?:at\s+)?(\d{1,2}(?::\d{2})?\s*(?:am|pm|AM|PM))',
    caseSensitive: false,
  );

  static final _frequencyMap = {
    'every day': 'daily',
    'daily': 'daily',
    'each day': 'daily',
    'every morning': 'daily',
    'every night': 'daily',
    'every evening': 'daily',
    'every week': 'weekly',
    'weekly': 'weekly',
    'once a week': 'weekly',
    'twice a week': 'weekly',
    'every month': 'monthly',
    'monthly': 'monthly',
    'once a month': 'monthly',
    'weekdays': 'weekdays',
    'on weekdays': 'weekdays',
    'weekends': 'weekends',
    'on weekends': 'weekends',
  };

  /// Keywords grouped by the app's real category ids (CategoryItem.defaults),
  /// so detected categories always resolve to a visible chip.
  static final _categoryKeywords = {
    'fitness': [
      'exercise',
      'walk',
      'run',
      'gym',
      'workout',
      'stretch',
      'yoga',
      'sport',
      'swim',
      'ride',
    ],
    'mind': [
      'meditate',
      'journal',
      'breathe',
      'pray',
      'reflect',
      'gratitude',
      'mindful',
    ],
    'focus': [
      'plan',
      'organize',
      'review',
      'focus',
      'deep work',
      'read',
      'study',
      'learn',
      'practice',
      'course',
      'book',
    ],
    'health': [
      'water',
      'sleep',
      'vitamin',
      'eat',
      'hydrate',
      'nutrition',
      'doctor',
    ],
    'discipline': [
      'clean',
      'tidy',
      'routine',
      'schedule',
      'wake',
      'limit',
      'avoid',
    ],
    'social': ['call', 'text', 'visit', 'connect', 'family', 'friend'],
    'creativity': ['draw', 'paint', 'write', 'music', 'create', 'design'],
  };

  /// Parse a natural language habit description.
  static HabitParserResult parse(String input) {
    var title = input.trim();
    String? frequency;
    String? time;
    String? category;

    // Extract time
    final timeMatch = _timeRegex.firstMatch(title);
    if (timeMatch != null) {
      time = timeMatch.group(1);
      title = title.replaceRange(timeMatch.start, timeMatch.end, '').trim();
    }

    // Extract frequency
    final lowerTitle = title.toLowerCase();
    for (final entry in _frequencyMap.entries) {
      if (lowerTitle.contains(entry.key)) {
        frequency = entry.value;
        title = title
            .replaceAll(
              RegExp(RegExp.escape(entry.key), caseSensitive: false),
              '',
            )
            .trim();
        break;
      }
    }

    // Default frequency to daily if not specified
    frequency ??= 'daily';

    // Detect category
    for (final entry in _categoryKeywords.entries) {
      for (final keyword in entry.value) {
        if (lowerTitle.contains(keyword)) {
          category = entry.key;
          break;
        }
      }
      if (category != null) break;
    }

    // Clean up title: remove trailing prepositions
    title = title.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (title.isEmpty) title = input.trim();

    return HabitParserResult(
      title: title,
      frequency: frequency,
      time: time,
      category: category,
    );
  }
}
