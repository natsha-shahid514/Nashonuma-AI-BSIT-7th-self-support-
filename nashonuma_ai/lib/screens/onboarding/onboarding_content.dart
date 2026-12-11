import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';

/// One onboarding slide.
class OnboardingSlide {
  const OnboardingSlide({
    required this.icon,
    required this.accent,
    required this.accentLight,
    required this.title,
    required this.titleUrdu,
    required this.body,
    required this.bodyUrdu,
    required this.badges,
  });

  final IconData icon;
  final Color accent;
  final Color accentLight;
  final String title;
  final String titleUrdu;
  final String body;
  final String bodyUrdu;

  /// Two small labels floating around the illustration.
  final List<(IconData, String)> badges;
}

/// The four introduction slides. Each one describes a feature the app is
/// built to provide. No results or numbers are shown here.
const onboardingSlides = <OnboardingSlide>[
  OnboardingSlide(
    icon: Icons.straighten_rounded,
    accent: AppColors.primary,
    accentLight: AppColors.primaryLight,
    title: 'Record growth, visit by visit',
    titleUrdu: 'ہر ملاقات پر نشوونما درج کریں',
    body: 'Create an anonymised profile for each child and record height or '
        'length, weight and, where appropriate, MUAC.',
    bodyUrdu: 'ہر بچے کا گمنام پروفائل بنائیں اور قد، وزن اور ضرورت ہو تو بازو کی پیمائش درج کریں۔',
    badges: [(Icons.height_rounded, 'Height'), (Icons.monitor_weight_outlined, 'Weight')],
  ),
  OnboardingSlide(
    icon: Icons.insights_rounded,
    accent: AppColors.secondary,
    accentLight: AppColors.secondaryLight,
    title: 'WHO-referenced assessment',
    titleUrdu: 'عالمی ادارہ صحت کے معیار کے مطابق جائزہ',
    body: 'Growth indicators are calculated using the WHO Child Growth '
        'Standards (0–5 years) and the WHO 2007 Growth Reference (5–19 years).',
    bodyUrdu: 'پیمائش کا موازنہ عالمی ادارہ صحت کے معیار سے کیا جاتا ہے، پیدائش سے ۱۹ سال تک۔',
    badges: [(Icons.child_care_rounded, '0–5 yrs'), (Icons.school_outlined, '5–19 yrs')],
  ),
  OnboardingSlide(
    icon: Icons.psychology_alt_rounded,
    accent: AppColors.info,
    accentLight: AppColors.infoLight,
    title: 'AI-assisted screening support',
    titleUrdu: 'مصنوعی ذہانت سے اسکریننگ میں مدد',
    body: 'A machine-learning model gives an additional screening signal. '
        'The WHO calculation remains the reference, and a health professional '
        'must confirm every result.',
    bodyUrdu: 'یہ صرف اسکریننگ میں مدد ہے، تشخیص نہیں۔ نتائج کی تصدیق ماہرِ صحت سے کروائیں۔',
    badges: [(Icons.fact_check_outlined, 'Screening'), (Icons.medical_services_outlined, 'Confirm')],
  ),
  OnboardingSlide(
    icon: Icons.cloud_off_rounded,
    accent: AppColors.secondaryDark,
    accentLight: AppColors.secondaryLight,
    title: 'Works offline, stays private',
    titleUrdu: 'انٹرنیٹ کے بغیر، ڈیٹا محفوظ',
    body: 'Everything is stored on this device. Track growth over time, '
        'view charts and export reports without an internet connection.',
    bodyUrdu: 'تمام معلومات اسی فون پر محفوظ رہتی ہیں۔ انٹرنیٹ کی ضرورت نہیں۔',
    badges: [(Icons.lock_outline_rounded, 'On device'), (Icons.picture_as_pdf_outlined, 'Reports')],
  ),
];
