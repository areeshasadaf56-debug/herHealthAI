import 'package:flutter/material.dart' hide Text;
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/app_text.dart';
import '../../theme/app_theme.dart';
import 'playful.dart';

/// Articles | Videos pill toggle from the design pack. The pink pill
/// slides between the two halves.
class LearnSegment extends StatelessWidget {
  final bool videos;
  final ValueChanged<bool> onChanged;

  const LearnSegment({
    super.key,
    required this.videos,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Container(
      height: 50,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutBack,
            alignment: (videos != rtl)
                ? Alignment.centerRight
                : Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              heightFactor: 1,
              child: Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.blushPink, AppColors.rosePink],
                  ),
                  borderRadius: BorderRadius.circular(22),
                ),
              ),
            ),
          ),
          Row(
            children: [
              _half(
                'Articles',
                !videos,
                () => onChanged(false),
                'learn-articles',
              ),
              _half('Videos', videos, () => onChanged(true), 'learn-videos'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _half(String label, bool on, VoidCallback tap, String key) {
    return Expanded(
      child: Semantics(
        button: true,
        selected: on,
        child: GestureDetector(
          key: ValueKey(key),
          behavior: HitTestBehavior.opaque,
          onTap: tap,
          child: Center(
            child: Text(
              label,
              style: AppTextStyles.sans(
                size: 14.5,
                weight: on ? FontWeight.w600 : FontWeight.w500,
                color: on ? AppColors.plumDeep : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Videos: short explainer topics. Each opens a YouTube search for that
/// topic in the browser (no video is hosted in the app).
class LearnVideoList extends StatelessWidget {
  const LearnVideoList({super.key});

  static const _videos = <(String, String, IconData, String)>[
    (
      'Menstrual Health 101',
      'How your cycle works',
      Icons.water_drop_outlined,
      'menstrual cycle explained',
    ),
    (
      'PCOS Basics',
      'Signs, causes and care',
      Icons.bubble_chart_outlined,
      'PCOS explained doctor',
    ),
    (
      'Endometriosis Guide',
      'What it is and when to see a doctor',
      Icons.local_florist_outlined,
      'endometriosis explained doctor',
    ),
    (
      'Easing Period Pain',
      'Gentle stretches and warmth',
      Icons.self_improvement_rounded,
      'period cramps relief yoga',
    ),
    (
      'Breathing for Calm',
      'A 5-minute reset',
      Icons.air_rounded,
      '5 minute breathing exercise anxiety',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Column(
      children: [
        for (var i = 0; i < _videos.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: PopIn(
              index: i,
              child: SquishTap(
                key: ValueKey('learn-video-$i'),
                onTap: () => launchUrl(
                  Uri.https('www.youtube.com', '/results', {
                    'search_query': _videos[i].$4,
                  }),
                  mode: LaunchMode.externalApplication,
                ),
                child: Container(
                  height: 96,
                  decoration: blushCard(),
                  clipBehavior: Clip.antiAlias,
                  child: Row(
                    children: [
                      Container(
                        width: 104,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [AppColors.blushPink, AppColors.dustyRose],
                          ),
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Icon(
                              _videos[i].$3,
                              size: 44,
                              color: Colors.white.withValues(alpha: 0.45),
                            ),
                            Container(
                              width: 36,
                              height: 36,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.play_arrow_rounded,
                                color: AppColors.plum,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _videos[i].$1,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.serif(size: 16),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _videos[i].$2,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.sans(
                                  size: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Watch on YouTube',
                                style: AppTextStyles.sans(
                                  size: 11.5,
                                  weight: FontWeight.w600,
                                  color: AppColors.dustyRose,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 10),
                        child: Icon(
                          rtl
                              ? Icons.chevron_left_rounded
                              : Icons.chevron_right_rounded,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        Text(
          'Videos open on YouTube and are not made by Wellness Saheli.',
          textAlign: TextAlign.center,
          style: AppTextStyles.sans(size: 11, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}
