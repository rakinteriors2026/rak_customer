import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_spacing.dart';
import 'package:rak_customer/core/theme/app_text.dart';
import 'package:rak_customer/features/auth/presentation/cubit/session_cubit.dart';
import 'dart:ui';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});
  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with TickerProviderStateMixin {
  static const _bgAsset = 'assets/photos/Warm Minimalist Tropical Living Room.png';
  static const _splashDuration = Duration(milliseconds: 3200);

  late final AnimationController _intro;
  late final AnimationController _progress;

  late final Animation<double> _bgZoom;
  late final Animation<double> _logoFade;
  late final Animation<double> _logoScale;
  late final Animation<double> _titleFade;
  late final Animation<Offset> _titleSlide;
  late final Animation<double> _lineWidth;
  late final Animation<double> _taglineFade;
  late final Animation<double> _footerFade;

  Animation<double> _interval(double begin, double end, [Curve c = Curves.easeOutCubic]) =>
      CurvedAnimation(parent: _intro, curve: Interval(begin, end, curve: c));

  @override
  void initState() {
    super.initState();

    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );
    _progress = AnimationController(vsync: this, duration: _splashDuration);

    _bgZoom = Tween<double>(begin: 1.0, end: 1.10).animate(
      CurvedAnimation(parent: _progress, curve: Curves.linear),
    );
    _logoFade = _interval(0.0, 0.40);
    _logoScale = Tween<double>(begin: 0.85, end: 1.0)
        .animate(_interval(0.0, 0.50, Curves.easeOutBack));
    _titleFade = _interval(0.25, 0.60);
    _titleSlide = Tween<Offset>(begin: const Offset(0, 0.4), end: Offset.zero)
        .animate(_interval(0.25, 0.60));
    _lineWidth = _interval(0.45, 0.75);
    _taglineFade = _interval(0.55, 0.90);
    _footerFade = _interval(0.70, 1.0);

    _intro.forward();
    _progress.forward().whenComplete(_navigateNext);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    precacheImage(const AssetImage(_bgAsset), context);
  }

  void _navigateNext() {
    if (!mounted) return;
    final session = context.read<SessionCubit>().state;
    context.go(session is SessionAuthenticated ? '/home' : '/login');
  }

  @override
  void dispose() {
    _intro.dispose();
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: AppColors.ink,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: AppColors.ink,
        extendBody: true,
        extendBodyBehindAppBar: true,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Background with slow zoom
            AnimatedBuilder(
              animation: _bgZoom,
              builder: (_, child) =>
                  Transform.scale(scale: _bgZoom.value, child: child),
              child: Image.asset(_bgAsset, fit: BoxFit.cover),
            ),

            // Gradient: photo visible at top, strong contrast at bottom
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.ink.withValues(alpha: 0.35),
                    AppColors.ink.withValues(alpha: 0.60),
                    AppColors.ink.withValues(alpha: 0.95),
                  ],
                  stops: const [0.0, 0.5, 1.0],
                ),
              ),
            ),

            SafeArea(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: context.s(28),
                  vertical: context.s(32),
                ),
                child: AnimatedBuilder(
                  animation: Listenable.merge([_intro, _progress]),
                  builder: (context, _) {
                    return Column(
                      children: [
                        const Spacer(flex: 3),

                        // Logo card (glass + glow)
                        FadeTransition(
                          opacity: _logoFade,
                          child: ScaleTransition(
                            scale: _logoScale,
                            child: _LogoCard(size: context.s(96)),
                          ),
                        ),
                        SizedBox(height: context.s(AppSpacing.lg)),
                        // Brand name
                        FadeTransition(
                          opacity: _titleFade,
                          child: SlideTransition(
                            position: _titleSlide,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(
                                  'RAK',
                                  style: textTheme.displaySmall?.copyWith(
                                    color: AppColors.white,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 4,
                                  ),
                                ),
                                SizedBox(width: context.s(10)),
                                Text(
                                  'INTERIORS',
                                  style: textTheme.titleMedium?.copyWith(
                                    color: AppColors.brass,
                                    fontWeight: FontWeight.w300,
                                    letterSpacing: 4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(height: context.s(AppSpacing.md)),

                        // Divider that grows from center
                        Container(
                          width: context.s(56) * _lineWidth.value,
                          height: 1.5,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(colors: [
                              AppColors.brass.withValues(alpha: 0),
                              AppColors.brass,
                              AppColors.brass.withValues(alpha: 0),
                            ]),
                          ),
                        ),
                        SizedBox(height: context.s(AppSpacing.md)),
                        // Tagline
                        FadeTransition(
                          opacity: _taglineFade,
                          child: Text(
                            'Spaces crafted for living.',
                            textAlign: TextAlign.center,
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.white.withValues(alpha: 0.88),
                              letterSpacing: 0.6,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),

                        const Spacer(flex: 4),

                        // Footer: progress + caption
                        FadeTransition(
                          opacity: _footerFade,
                          child: Column(
                            children: [
                              SizedBox(
                                width: context.s(140),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: _progress.value,
                                    minHeight: 2.5,
                                    backgroundColor:
                                        AppColors.white.withValues(alpha: 0.16),
                                    valueColor:
                                        const AlwaysStoppedAnimation<Color>(
                                            AppColors.brass),
                                  ),
                                ),
                              ),
                              SizedBox(height: context.s(14)),
                              Text(
                                'CRAFTING HOMES SINCE 2011',
                                style: AppText.caption2.copyWith(
                                  color: AppColors.white.withValues(alpha: 0.65),
                                  letterSpacing: 2.2,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
class _LogoCard extends StatelessWidget {
  const _LogoCard({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * 0.25);
    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: AppColors.brass.withValues(alpha: 0.25),
            blurRadius: 40,
            spreadRadius: 2,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            width: size,
            height: size,
            padding: EdgeInsets.all(size * 0.18),
            decoration: BoxDecoration(
              color: AppColors.ink,
              borderRadius: radius,
              border: Border.all(
                color: AppColors.brass.withValues(alpha: 0.5),
                width: 1,
              ),
            ),
            child: Image.asset(
              'assets/branding/rak_logo.png',
              fit: BoxFit.contain,
            ),
          ),
        ),
      ),
    );
  }
}