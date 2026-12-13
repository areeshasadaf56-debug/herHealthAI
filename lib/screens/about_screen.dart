import 'package:flutter/material.dart' hide Text;
import '../l10n/app_text.dart';
import '../theme/app_theme.dart';
import '../widgets/collapsing_title.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        top: false,
        child: CollapsingTitlePage(
          title: 'About',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Image.asset(
                'assets/brand/mark.png',
                width: 72,
                height: 72,
                filterQuality: FilterQuality.medium,
                semanticLabel: tr('Wellness Saheli logo'),
              ),
              const SizedBox(height: 14),
              Text('Wellness Saheli', style: AppTextStyles.serif(size: 20)),
              const SizedBox(height: 4),
              Text(
                'Version 1.0.0',
                style: AppTextStyles.sans(
                  size: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 24),
              _section(
                'Our Mission',
                'Wellness Saheli is a cycle tracking companion built to help you understand your body, plan ahead, and access clear, reliable health information — all in one private space. We believe understanding your cycle shouldn\'t require a medical degree, and that good health information should be simple, honest, and judgment-free.',
              ),
              _section(
                'What You Can Do',
                'Track your period, symptoms, and mood day to day. See predictions for your next period and fertile window. Learn about your cycle phases, contraception options, and conditions like PCOS and endometriosis in plain language. Everything is designed to be private, simple, and genuinely useful.',
              ),
              _section(
                'Why We Built This',
                'So many people grow up with little to no real education about their own bodies. Wellness Saheli exists to close that gap — combining everyday cycle tracking with clear, medically grounded explanations, so you can make informed decisions about your health with confidence.',
              ),
              _section(
                'A Note on Medical Advice',
                'This app is an educational and tracking tool, not a substitute for professional medical care. Always consult a qualified doctor for diagnosis, treatment, or any health concerns specific to you.',
              ),
              const SizedBox(height: 8),
              Text(
                'Made with care, for anyone who has ever wished their body came with an instruction manual.',
                style: AppTextStyles.sans(
                  size: 12,
                  color: AppColors.textSecondary,
                ).copyWith(fontStyle: FontStyle.italic, height: 1.5),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(String heading, String body) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            heading,
            style: AppTextStyles.sans(
              size: 14,
              weight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: AppTextStyles.sans(
              size: 13,
              color: AppColors.textSecondary,
            ).copyWith(height: 1.6),
          ),
        ],
      ),
    );
  }
}
