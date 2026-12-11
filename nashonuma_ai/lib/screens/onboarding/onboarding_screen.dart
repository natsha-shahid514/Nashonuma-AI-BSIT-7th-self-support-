import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../app/routes.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../widgets/app_button.dart';
import '../../widgets/brand_mark.dart';
import '../../widgets/page_dots.dart';
import 'onboarding_content.dart';
import 'onboarding_illustration.dart';
import '../../l10n/format.dart';
import '../../l10n/translate.dart';

/// Introduction slides. On the last slide the user must confirm they
/// understand the app is for screening support before continuing.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageController = PageController();
  int _index = 0;
  bool _acknowledged = false;
  bool _saving = false;

  bool get _isLast => _index == onboardingSlides.length - 1;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goTo(int page) => _pageController.animateToPage(
        page,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );

  Future<void> _finish() async {
    setState(() => _saving = true);
    final preferences = AppScope.of(context).preferences;
    try {
      await preferences.setOnboardingComplete(true);
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed(AppRoutes.home);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('Could not save your progress. Please try again.'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Top bar: logo and Skip.
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.md, AppSpacing.sm, 0),
              child: Row(
                children: [
                  const BrandMark(size: 34),
                  const SizedBox(width: AppSpacing.sm),
                  Text(appNameText(context), style: text.titleMedium),
                  const Spacer(),
                  AnimatedOpacity(
                    opacity: _isLast ? 0 : 1,
                    duration: const Duration(milliseconds: 200),
                    child: TextButton(
                      onPressed: _isLast ? null : () => _goTo(onboardingSlides.length - 1),
                      child: Text(context.tr('Skip')),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: onboardingSlides.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (context, i) => _SlideView(slide: onboardingSlides[i]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl),
              child: Column(
                children: [
                  PageDots(count: onboardingSlides.length, index: _index),
                  const SizedBox(height: AppSpacing.lg),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOut,
                    child: _isLast
                        ? _Acknowledgement(
                            value: _acknowledged,
                            onChanged: (v) => setState(() => _acknowledged = v),
                          )
                        : const SizedBox(width: double.infinity),
                  ),
                  Row(
                    children: [
                      if (_index > 0) ...[
                        SizedBox.square(
                          dimension: 54,
                          child: OutlinedButton(
                            onPressed: () => _goTo(_index - 1),
                            style: OutlinedButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: const Size.square(54),
                            ),
                            child: Icon(Icons.arrow_back_rounded, semanticLabel: context.tr('Back')),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                      ],
                      Expanded(
                        child: _isLast
                            ? AppButton(
                                label: context.tr('Get started'),
                                trailingIcon: Icons.arrow_forward_rounded,
                                isLoading: _saving,
                                onPressed: _acknowledged ? _finish : null,
                              )
                            : AppButton(
                                label: context.tr('Next'),
                                trailingIcon: Icons.arrow_forward_rounded,
                                onPressed: () => _goTo(_index + 1),
                              ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlideView extends StatelessWidget {
  const _SlideView({required this.slide});

  final OnboardingSlide slide;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final illustration = math.min(constraints.maxWidth * 0.72, constraints.maxHeight * 0.5);
        return SingleChildScrollView(
          padding: AppSpacing.screen,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OnboardingIllustration(slide: slide, size: illustration),
                const SizedBox(height: AppSpacing.xl),
                // English mode keeps the app's "English with Urdu underneath" style;
                // Urdu mode shows just the Urdu.
                if (context.isUrdu) ...[
                  Text(slide.titleUrdu, style: text.headlineMedium, textAlign: TextAlign.center),
                  const SizedBox(height: AppSpacing.md),
                  Text(slide.bodyUrdu, style: text.bodyLarge, textAlign: TextAlign.center),
                ] else ...[
                  Text(slide.title, style: text.headlineMedium, textAlign: TextAlign.center),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    slide.titleUrdu,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.center,
                    style: AppTypography.urdu(text.titleMedium).copyWith(color: slide.accent),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(slide.body, style: text.bodyLarge, textAlign: TextAlign.center),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    slide.bodyUrdu,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.center,
                    style: AppTypography.urdu(text.bodyMedium),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Acknowledgement extends StatelessWidget {
  const _Acknowledgement({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Material(
        color: value ? AppColors.secondaryLight : AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: () => onChanged(!value),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.sm),
            child: Row(
              children: [
                Checkbox(value: value, onChanged: (v) => onChanged(v ?? false)),
                Expanded(
                  child: Text(context.tr('I understand this app supports screening and does not diagnose. Results need a health professional’s confirmation.'),
                    style: text.bodySmall?.copyWith(color: AppColors.textPrimary),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
