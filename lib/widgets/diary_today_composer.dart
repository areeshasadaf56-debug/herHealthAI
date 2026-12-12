import 'package:flutter/material.dart' hide Text;

import '../l10n/app_text.dart';
import '../models/health_profile.dart';
import '../services/health_profile_service.dart';
import '../theme/app_theme.dart';
import 'diary_entry_dialog.dart';
import 'editorial.dart';

/// The Diary page from the design: "How are you feeling today?" faces,
/// Lifestyle selects and a Notes box.
///
/// Everything here is real data. The faces set the mood saved with the
/// note. The Lifestyle selects read and write the same profile fields as
/// Settings > Edit profile (exercise frequency, diet quality, average
/// sleep), saved as soon as one changes. Notes are saved as a diary entry
/// through the same path as the "Write" dialog.
class DiaryTodayComposer extends StatefulWidget {
  final HealthProfile profile;
  final VoidCallback onSaved;

  const DiaryTodayComposer({
    super.key,
    required this.profile,
    required this.onSaved,
  });

  @override
  State<DiaryTodayComposer> createState() => _DiaryTodayComposerState();
}

class _DiaryTodayComposerState extends State<DiaryTodayComposer> {
  /// Five faces, best to worst. The stored mood string keeps the
  /// "emoji Word" shape the rest of the app already reads.
  static const _moods = <(String, String, Color)>[
    ('😄', 'Happy', Color(0xFFF3C969)),
    ('🙂', 'Calm', Color(0xFFF2CF7E)),
    ('😐', 'Neutral', Color(0xFFE8B4AE)),
    ('😟', 'Anxious', Color(0xFFD9C3E3)),
    ('😢', 'Sad', Color(0xFFBFA5CF)),
  ];

  static const _exerciseOptions = ['Never', '1-2x/week', '3+/week'];
  static const _dietOptions = ['Poor', 'Average', 'Good'];
  static const _sleepOptions = <(String, double)>[
    ('Under 6h', 5.5),
    ('6-7h', 6.5),
    ('7-8h', 7.5),
    ('8h+', 8.5),
  ];

  final _notes = TextEditingController();
  String? _mood;
  bool _saving = false;
  late String? _exercise = widget.profile.lifestyle.exerciseFrequency;
  late String? _diet = widget.profile.lifestyle.dietQuality;
  late double? _sleep = widget.profile.lifestyle.averageSleepHours;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  String? get _sleepLabel {
    final h = _sleep;
    if (h == null) return null;
    if (h < 6) return 'Under 6h';
    if (h < 7) return '6-7h';
    if (h < 8) return '7-8h';
    return '8h+';
  }

  Future<void> _saveLifestyle(Lifestyle Function(Lifestyle) change) async {
    try {
      await HealthProfileService().updateProfile(
        (p) => p.copyWith(lifestyle: change(p.lifestyle)),
      );
    } catch (e) {
      debugPrint('Lifestyle save failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Couldn't save. Please try again.")),
        );
      }
    }
  }

  Future<void> _saveNote() async {
    final text = _notes.text.trim();
    if (text.isEmpty || _saving) return;
    setState(() => _saving = true);
    final mood = _mood;
    final ok = await saveDiaryEntry(
      context,
      text: text,
      mood: mood,
      onSaved: widget.onSaved,
    );
    if (!mounted) return;
    setState(() {
      _saving = false;
      if (ok) {
        _notes.clear();
        _mood = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'How are you feeling today?',
          style: AppTextStyles.serif(size: 19, weight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        SoftCard(
          radius: 22,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              for (final (emoji, word, tint) in _moods)
                _MoodFace(
                  emoji: emoji,
                  label: word,
                  tint: tint,
                  selected: _mood == '$emoji $word',
                  onTap: () => setState(
                    () =>
                        _mood = _mood == '$emoji $word' ? null : '$emoji $word',
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Text(
          'Lifestyle',
          style: AppTextStyles.serif(size: 19, weight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        _LifestyleRow(
          icon: Icons.fitness_center_outlined,
          label: 'Exercise',
          value: _exercise,
          options: _exerciseOptions,
          onChanged: (v) {
            setState(() => _exercise = v);
            _saveLifestyle((l) => l.copyWith(exerciseFrequency: v));
          },
        ),
        _LifestyleRow(
          icon: Icons.restaurant_outlined,
          label: 'Diet Quality',
          value: _diet,
          options: _dietOptions,
          onChanged: (v) {
            setState(() => _diet = v);
            _saveLifestyle((l) => l.copyWith(dietQuality: v));
          },
        ),
        _LifestyleRow(
          icon: Icons.bedtime_outlined,
          label: 'Sleep',
          value: _sleepLabel,
          options: [for (final (l, _) in _sleepOptions) l],
          onChanged: (v) {
            final hours = _sleepOptions.firstWhere((o) => o.$1 == v).$2;
            setState(() => _sleep = hours);
            _saveLifestyle((l) => l.copyWith(averageSleepHours: hours));
          },
        ),
        const SizedBox(height: 18),
        Text(
          'Notes',
          style: AppTextStyles.serif(size: 19, weight: FontWeight.w600),
        ),
        const SizedBox(height: 10),
        SoftCard(
          radius: 18,
          padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  key: const ValueKey('diary-inline-notes'),
                  controller: _notes,
                  minLines: 1,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  style: AppTextStyles.sans(size: 13.5),
                  decoration: InputDecoration(
                    hintText: tr('Write something…'),
                    hintStyle: AppTextStyles.sans(
                      size: 13,
                      color: AppColors.textSecondary,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _notes,
                builder: (context, value, _) {
                  final canSave = value.text.trim().isNotEmpty && !_saving;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: IconButton(
                      key: const ValueKey('diary-inline-save'),
                      tooltip: tr('Save'),
                      onPressed: canSave ? _saveNote : null,
                      icon: _saving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.check_rounded),
                      color: Colors.white,
                      disabledColor: AppColors.textSecondary,
                      style: IconButton.styleFrom(
                        backgroundColor: canSave
                            ? AppColors.plum
                            : AppColors.blushPink,
                        shape: const CircleBorder(),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MoodFace extends StatelessWidget {
  final String emoji;
  final String label;
  final Color tint;
  final bool selected;
  final VoidCallback onTap;

  const _MoodFace({
    required this.emoji,
    required this.label,
    required this.tint,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: tr(label),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: tint.withValues(alpha: selected ? 1 : 0.55),
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? AppColors.plum : Colors.transparent,
              width: 2,
            ),
          ),
          alignment: Alignment.center,
          child: Text(emoji, style: const TextStyle(fontSize: 24)),
        ),
      ),
    );
  }
}

class _LifestyleRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? value;
  final List<String> options;
  final ValueChanged<String> onChanged;

  const _LifestyleRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.plum),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              label,
              style: AppTextStyles.sans(size: 14, weight: FontWeight.w500),
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
            decoration: BoxDecoration(
              color: AppColors.paper,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: options.contains(value) ? value : null,
                hint: Text('Select', style: AppTextStyles.sans(size: 13)),
                isDense: true,
                borderRadius: BorderRadius.circular(16),
                dropdownColor: AppColors.paper,
                icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
                style: AppTextStyles.sans(
                  size: 13,
                  color: AppColors.textPrimary,
                ),
                items: [
                  for (final o in options)
                    DropdownMenuItem(value: o, child: Text(o)),
                ],
                onChanged: (v) {
                  if (v != null) onChanged(v);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
