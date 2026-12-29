import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_text.dart';
import 'package:rak_customer/features/auth/presentation/cubit/session_cubit.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});
  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with TickerProviderStateMixin {
  static const _bgAsset = 'assets/photos/Warm Minimalist Tropical Living Room.png';
  static const _splashDuration = Duration(milliseconds: 3000);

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

  Animation<double> _interval(
    double begin,
    double end, [
    Curve c = Curves.easeOutCubic,
  ]) =>
      CurvedAnimation(parent: _intro, curve: Interval(begin, end, curve: c));

  @override
  void initState() {
    super.initState();

    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _progress = AnimationController(vsync: this, duration: _splashDuration);

    _bgZoom = Tween<double>(begin: 1.02, end: 1.09).animate(
      CurvedAnimation(parent: _progress, curve: Curves.easeOut),
    );
    _logoFade = _interval(0.0, 0.38);
    _logoScale = Tween<double>(begin: 0.90, end: 1.0).animate(
      _interval(0.0, 0.50, Curves.easeOutCubic),
    );
    _titleFade = _interval(0.24, 0.60);
    _titleSlide = Tween<Offset>(
      begin: const Offset(0, 0.25),
      end: Offset.zero,
    ).animate(_interval(0.24, 0.60));
    _lineWidth = _interval(0.42, 0.76);
    _taglineFade = _interval(0.52, 0.88);
    _footerFade = _interval(0.68, 1.0);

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
            // Background interior photo with gentle Ken Burns zoom
            AnimatedBuilder(
              animation: _bgZoom,
              builder: (_, child) =>
                  Transform.scale(scale: _bgZoom.value, child: child),
              child: Image.asset(_bgAsset, fit: BoxFit.cover),
            ),

            // Warm espresso editorial gradient overlay
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.ink.withValues(alpha: 0.22),
                    AppColors.ink.withValues(alpha: 0.48),
                    AppColors.ink.withValues(alpha: 0.88),
                    AppColors.ink,
                  ],
                  stops: const [0.0, 0.42, 0.78, 1.0],
                ),
              ),
            ),

            SafeArea(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: context.s(32),
                  vertical: context.s(28),
                ),
                child: AnimatedBuilder(
                  animation: Listenable.merge([_intro, _progress]),
                  builder: (context, _) {
                    return Column(
                      children: [
                        // Subtle top eyebrow
                        FadeTransition(
                          opacity: _taglineFade,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: context.s(18),
                                height: 0.7,
                                color: AppColors.brass.withValues(alpha: 0.65),
                              ),
                              SizedBox(width: context.s(10)),
                              Text(
                                'EST. 2011 · KERALA',
                                style: AppText.caption2.copyWith(
                                  fontSize: 9.5,
                                  color: AppColors.white.withValues(alpha: 0.72),
                                  letterSpacing: 2.2,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              SizedBox(width: context.s(10)),
                              Container(
                                width: context.s(18),
                                height: 0.7,
                                color: AppColors.brass.withValues(alpha: 0.65),
                              ),
                            ],
                          ),
                        ),

                        const Spacer(flex: 4),

                        // Refined frosted glass logo mark
                        FadeTransition(
                          opacity: _logoFade,
                          child: ScaleTransition(
                            scale: _logoScale,
                            child: _LogoMark(size: context.s(76)),
                          ),
                        ),
                        SizedBox(height: context.s(20)),

                        // Wordmark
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
                                  style: AppText.screenTitle.copyWith(
                                    fontSize: 23,
                                    color: AppColors.white,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 5,
                                  ),
                                ),
                                SizedBox(width: context.s(8)),
                                Text(
                                  'INTERIORS',
                                  style: AppText.label.copyWith(
                                    fontSize: 12.5,
                                    color: AppColors.brass,
                                    fontWeight: FontWeight.w400,
                                    letterSpacing: 3.8,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(height: context.s(14)),

                        // Animated hairline brass divider
                        Container(
                          width: context.s(44) * _lineWidth.value,
                          height: 1,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                AppColors.brass.withValues(alpha: 0),
                                AppColors.brass.withValues(alpha: 0.9),
                                AppColors.brass.withValues(alpha: 0),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(height: context.s(14)),

                        // Tagline
                        FadeTransition(
                          opacity: _taglineFade,
                          child: Text(
                            'Spaces crafted for living.',
                            textAlign: TextAlign.center,
                            style: AppText.caption.copyWith(
                              fontSize: 12.5,
                              color: AppColors.white.withValues(alpha: 0.8),
                              fontWeight: FontWeight.w400,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),

                        const Spacer(flex: 3),

                        // Minimal footer: hairline progress + caption
                        FadeTransition(
                          opacity: _footerFade,
                          child: Column(
                            children: [
                              SizedBox(
                                width: context.s(110),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(2),
                                  child: LinearProgressIndicator(
                                    value: _progress.value,
                                    minHeight: 1.8,
                                    backgroundColor:
                                        AppColors.white.withValues(alpha: 0.14),
                                    valueColor:
                                        const AlwaysStoppedAnimation<Color>(
                                          AppColors.brass,
                                        ),
                                  ),
                                ),
                              ),
                              SizedBox(height: context.s(12)),
                              Text(
                                'BESPOKE INTERIORS & CURATED FURNITURE',
                                textAlign: TextAlign.center,
                                style: AppText.caption2.copyWith(
                                  fontSize: 9,
                                  color: AppColors.white.withValues(alpha: 0.55),
                                  letterSpacing: 1.8,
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

class _LogoMark extends StatelessWidget {
  const _LogoMark({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * 0.26);
    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: AppColors.brass.withValues(alpha: 0.16),
            blurRadius: 28,
            spreadRadius: 1,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            width: size,
            height: size,
            padding: EdgeInsets.all(size * 0.2),
            decoration: BoxDecoration(
              color: AppColors.ink.withValues(alpha: 0.44),
              borderRadius: radius,
              border: Border.all(
                color: AppColors.brass.withValues(alpha: 0.42),
                width: 0.9,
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