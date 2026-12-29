import 'package:flutter/material.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_spacing.dart';

class AppShimmer extends StatefulWidget {
  const AppShimmer({super.key, required this.child});

  final Widget child;

  @override
  State<AppShimmer> createState() => _AppShimmerState();
}

class _AppShimmerState extends State<AppShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1350),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final slide = (_controller.value * 2) - 1;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment(-1.4 + slide, -0.2),
              end: Alignment(0.4 + slide, 0.2),
              colors: const [
                AppColors.soft,
                AppColors.canvas,
                AppColors.soft,
              ],
              stops: const [0.1, 0.5, 0.9],
            ).createShader(bounds);
          },
          child: child,
        );
      },
    );
  }
}

class ShimmerBox extends StatelessWidget {
  const ShimmerBox({
    super.key,
    this.width,
    required this.height,
    this.radius = 12,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width == null ? double.infinity : context.s(width!),
      height: context.s(height),
      decoration: BoxDecoration(
        color: AppColors.soft,
        borderRadius: BorderRadius.circular(context.s(radius)),
      ),
    );
  }
}

class ShimmerListSkeleton extends StatelessWidget {
  const ShimmerListSkeleton({super.key, this.itemCount = 4});

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: context.figPagePadding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < itemCount; i++) ...[
            AppShimmer(
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.all(context.s(14)),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(context.s(14)),
                  border: Border.all(color: AppColors.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const ShimmerBox(width: 140, height: 14, radius: 6),
                    SizedBox(height: context.s(8)),
                    const ShimmerBox(height: 12, radius: 6),
                    SizedBox(height: context.s(6)),
                    const ShimmerBox(width: 210, height: 12, radius: 6),
                  ],
                ),
              ),
            ),
            if (i < itemCount - 1) SizedBox(height: context.s(AppSpacing.sm)),
          ],
        ],
      ),
    );
  }
}

class ShimmerHorizontalRail extends StatelessWidget {
  const ShimmerHorizontalRail({
    super.key,
    this.height = 185,
    this.cardWidth = 175,
  });

  final double height;
  final double cardWidth;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: context.s(height),
      width: double.infinity,
      child: ClipRect(
        child: AppShimmer(
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 3,
            separatorBuilder: (_, _) => SizedBox(width: context.s(12)),
            itemBuilder: (_, _) => ShimmerBox(
              width: cardWidth,
              height: height,
              radius: 14,
            ),
          ),
        ),
      ),
    );
  }
}
