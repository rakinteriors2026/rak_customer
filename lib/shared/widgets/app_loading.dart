import 'package:flutter/material.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/shared/widgets/app_shimmer.dart';

class AppLoading extends StatelessWidget {
  const AppLoading({super.key, this.message, this.itemCount = 4});

  final String? message;
  final int itemCount;

  @override
  Widget build(BuildContext context) {
    if (message == null) {
      return ShimmerListSkeleton(itemCount: itemCount);
    }
    return Column(
      children: [
        Expanded(child: ShimmerListSkeleton(itemCount: itemCount)),
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Text(
            message!,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.muted),
          ),
        ),
      ],
    );
  }
}
