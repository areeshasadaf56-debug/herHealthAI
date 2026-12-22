import '../models/health_profile.dart';

const int _maxDiaryEntries = 5;

/// What Saheli is told about her besides the messages: the latest diary
/// entries while "AI can read my diary" is on, otherwise nothing (null).
///
/// The Data & Privacy page lists exactly this. Don't add anything here
/// without changing that page too.
Map<String, dynamic>? chatProfileContext(HealthProfile profile) {
  final entries = profile.diaryEntries;
  if (!profile.privacySettings.aiCanAccessDiary || entries.isEmpty) return null;

  final byDate = [...entries]..sort((a, b) => a.date.compareTo(b.date));
  final skip = byDate.length - _maxDiaryEntries;
  return {
    'recent_diary_entries': [
      for (final e in byDate.skip(skip < 0 ? 0 : skip))
        {
          'date': e.date.toIso8601String(),
          'mood': e.mood,
          'symptom_tags': e.symptomTags,
          'text': e.text,
        },
    ],
  };
}
