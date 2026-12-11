import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../app/routes.dart';
import '../../l10n/translate.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../utils/app_strings.dart';
import '../../widgets/brand_mark.dart';

/// Animated brand splash. Goes to onboarding the first time, then to home.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  /// How long the splash stays on screen.
  static const displayDuration = Duration(milliseconds: 2400);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  late final Animation<double> _logoScale = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.0, 0.55, curve: Curves.easeOutBack),
  );
  late final Animation<double> _logoFade = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.0, 0.4, curve: Curves.easeOut),
  );
  late final Animation<double> _textFade = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.35, 0.8, curve: Curves.easeOut),
  );
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _controller.forward();
    _timer = Timer(SplashScreen.displayDuration, _continue);
  }

  void _continue() {
    if (!mounted) return;
    final done = AppScope.of(context).preferences.onboardingComplete;
    final name = done ? AppRoutes.home : AppRoutes.onboarding;
    final navigator = Navigator.of(context);
    final splashRoute = ModalRoute.of(context)!;
    if (splashRoute.isCurrent) {
      navigator.pushReplacementNamed(name);
    } else {
      // The lock screen is on top: swap the splash out underneath it.
      navigator.replace(oldRoute: splashRoute, newRoute: AppRoutes.onGenerateRoute(RouteSettings(name: name)));
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final onDark = text.bodyMedium?.copyWith(color: AppColors.textOnDark.withValues(alpha: 0.85));

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: const Color(0x00000000)),
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(gradient: AppColors.splashGradient),
          child: Stack(
            children: [
              // Decorative rings.
              const Positioned(top: -90, right: -70, child: _Ring(size: 260)),
              const Positioned(bottom: -120, left: -90, child: _Ring(size: 320)),
              SafeArea(
                child: Padding(
                  padding: AppSpacing.screen,
                  child: Column(
                    children: [
                      const Spacer(flex: 3),
                      FadeTransition(
                        opacity: _logoFade,
                        child: ScaleTransition(
                          scale: _logoScale,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(34),
                              boxShadow: const [
                                BoxShadow(color: Color(0x33000000), blurRadius: 30, offset: Offset(0, 14)),
                              ],
                            ),
                            child: const BrandMark(size: 112, onDark: true),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      FadeTransition(
                        opacity: _textFade,
                        child: Column(
                          children: [
                            if (context.isUrdu) ...[
                              Text(
                                AppStrings.appNameUrdu,
                                style: text.displaySmall?.copyWith(color: AppColors.textOnDark),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Text(AppStrings.taglineUrdu, style: onDark, textAlign: TextAlign.center),
                            ] else ...[
                              Text(
                                AppStrings.appName,
                                style: text.displaySmall?.copyWith(color: AppColors.textOnDark),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                AppStrings.appNameUrdu,
                                textDirection: TextDirection.rtl,
                                style: AppTypography.urdu(text.titleLarge)
                                    .copyWith(color: AppColors.secondaryLight),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Text(AppStrings.tagline, style: onDark, textAlign: TextAlign.center),
                              Text(
                                AppStrings.taglineUrdu,
                                style: AppTypography.urdu(onDark),
                                textDirection: TextDirection.rtl,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ],
                        ),
                      ),
                      const Spacer(flex: 3),
                      SizedBox(
                        width: 140,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          child: AnimatedBuilder(
                            animation: _controller,
                            builder: (_, _) => LinearProgressIndicator(
                              value: _controller.value,
                              minHeight: 4,
                              color: AppColors.textOnDark,
                              backgroundColor: AppColors.textOnDark.withValues(alpha: 0.2),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Text(
                        context.tr(AppStrings.institution),
                        style: text.bodySmall?.copyWith(
                          color: AppColors.textOnDark.withValues(alpha: 0.7),
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Ring extends StatelessWidget {
  const _Ring({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.textOnDark.withValues(alpha: 0.08), width: 28),
      ),
    );
  }
}
