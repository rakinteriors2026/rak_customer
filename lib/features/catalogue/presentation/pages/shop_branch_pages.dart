import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rak_customer/core/di/injection.dart';
import 'package:rak_customer/core/domain/entities/shop_branch.dart';
import 'package:rak_customer/core/domain/result.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_spacing.dart';
import 'package:rak_customer/core/theme/app_text.dart';
import 'package:rak_customer/features/catalogue/domain/usecases/list_shop_branches.dart';
import 'package:rak_customer/features/catalogue/presentation/cubit/shop_branch_cubit.dart';
import 'package:rak_customer/shared/widgets/app_shimmer.dart';
import 'package:rak_customer/shared/widgets/fig_text.dart';
import 'package:rak_customer/shared/widgets/rak_button.dart';
import 'package:rak_customer/shared/widgets/rak_info_card.dart';
import 'package:rak_customer/shared/widgets/rak_page.dart';
import 'package:rak_customer/shared/widgets/rak_status_banner.dart';

class ChooseBranchPage extends StatefulWidget {
  const ChooseBranchPage({super.key});

  @override
  State<ChooseBranchPage> createState() => _ChooseBranchPageState();
}

class _ChooseBranchPageState extends State<ChooseBranchPage> {
  late final Future<Result<List<ShopBranch>>> _branchesFuture;

  @override
  void initState() {
    super.initState();
    _branchesFuture = sl<ListShopBranches>()();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Result<List<ShopBranch>>>(
      future: _branchesFuture,
      builder: (context, snapshot) {
        final loading =
            snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData;
        final branches = snapshot.data?.valueOrNull ?? const <ShopBranch>[];
        return BlocBuilder<ShopBranchCubit, ShopBranch>(
          bloc: sl<ShopBranchCubit>(),
          builder: (context, selected) {
            return RakPage(
              title: 'Choose your branch',
              subtitle: 'Browse products available near you.',
              titleStyle: AppText.title.copyWith(
                fontSize: 16.5,
                fontWeight: FontWeight.w700,
              ),
              onBack: () => context.pop(),
              child: loading
                  ? const ShimmerListSkeleton(itemCount: 4)
                  : ListView(
                      padding: context.figPagePadding,
                      children: [
                        RakStatusBanner(text: selected.label),
                        const SizedBox(height: AppSpacing.sm),
                        FigText(
                          'Select the location closest to you. Availability may vary by branch.',
                          style: AppText.body.copyWith(fontSize: 12),
                          color: AppColors.muted,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        for (final branch in branches) ...[
                          RakInfoCard(
                            titleStyle: Theme.of(context).textTheme.titleSmall,
                            detailStyle: Theme.of(context).textTheme.bodySmall,
                            title: branch.name,
                            detail: branch.area,
                            onTap: () async {
                              await sl<ShopBranchCubit>().select(branch.id);
                              if (context.mounted) context.pop();
                            },
                          ),
                          const SizedBox(height: AppSpacing.sm),
                        ],
                      ],
                    ),
            );
          },
        );
      },
    );
  }
}

class BranchUnavailablePage extends StatelessWidget {
  const BranchUnavailablePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ShopBranchCubit, ShopBranch>(
      bloc: sl<ShopBranchCubit>(),
      builder: (context, branch) {
        return RakPage(
          title: 'Unavailable here',
          subtitle: 'This item is not available at this branch.',
          onBack: () => context.pop(),
          child: ListView(
            padding: context.figPagePadding,
            children: [
              RakStatusBanner(text: branch.label),
              const SizedBox(height: AppSpacing.sm),
              FigText(
                'Choose another branch or browse products available at your selected location.',
                style: AppText.body,
                color: AppColors.muted,
              ),
              const SizedBox(height: AppSpacing.sm),
              RakButton(
                label: 'Choose another branch',
                onPressed: () => context.push('/shop/branch'),
              ),
              const SizedBox(height: AppSpacing.sm),
              RakButton(
                label: 'Browse available products',
                style: RakButtonStyle.secondary,
                onPressed: () => context.go('/shop'),
              ),
              const SizedBox(height: AppSpacing.sm),
              RakButton(
                label: 'Contact customer support',
                style: RakButtonStyle.secondary,
                onPressed: () => context.push('/account/customer-support'),
              ),
            ],
          ),
        );
      },
    );
  }
}
