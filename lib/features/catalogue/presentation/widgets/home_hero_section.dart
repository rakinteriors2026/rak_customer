import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rak_customer/core/di/injection.dart';
import 'package:rak_customer/core/domain/entities/shop_branch.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_text.dart';
import 'package:rak_customer/features/catalogue/presentation/cubit/shop_branch_cubit.dart';
import 'package:rak_customer/shared/widgets/fig_text.dart';

class HomeHeader extends StatefulWidget {
  const HomeHeader({super.key});

  @override
  State<HomeHeader> createState() => _HomeHeaderState();
}

class _HomeHeaderState extends State<HomeHeader> {
  @override
  void initState() {
    super.initState();
    sl<ShopBranchCubit>().load();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.s(24),
        context.s(context.figHeightConstrained ? 8 : 14),
        context.s(24),
        context.s(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Text(
                      'RAK',
                      style: AppText.title.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.5,
                        color: AppColors.ink,
                      ),
                    ),
                    SizedBox(width: context.s(6)),
                    Flexible(
                      child: Text(
                        'INTERIORS',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption.copyWith(
                          fontWeight: FontWeight.w500,
                          letterSpacing: 2.0,
                          color: AppColors.muted,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: context.s(3)),
                GestureDetector(
                  onTap: () => context.push('/shop/branch'),
                  child: BlocBuilder<ShopBranchCubit, ShopBranch>(
                    bloc: sl<ShopBranchCubit>(),
                    builder: (context, branch) {
                      return Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: context.s(7),
                          vertical: context.s(2.5),
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.canvas,
                          borderRadius: BorderRadius.circular(context.s(6)),
                          border: Border.all(
                            color: AppColors.line.withValues(alpha: 0.85),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              CupertinoIcons.location_solid,
                              size: context.s(10),
                              color: AppColors.brass,
                            ),
                            SizedBox(width: context.s(3)),
                            Flexible(
                              child: Text(
                                'Branch: ${branch.name}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.caption2.copyWith(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 10,
                                  color: AppColors.ink,
                                ),
                              ),
                            ),
                            SizedBox(width: context.s(3)),
                            Icon(
                              CupertinoIcons.chevron_down,
                              size: context.s(8.5),
                              color: AppColors.muted,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: context.s(12)),
          IconButton(
            onPressed: () => context.go('/account'),
            tooltip: 'Account',
            padding: EdgeInsets.zero,
            constraints: BoxConstraints.tight(Size.square(context.s(40))),
            icon: Container(
              width: context.s(38),
              height: context.s(38),
              decoration: const BoxDecoration(
                color: AppColors.canvas,
                shape: BoxShape.circle,
              ),
              child: Icon(
                CupertinoIcons.person,
                size: context.s(18),
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class EditorialHomeHero extends StatelessWidget {
  const EditorialHomeHero({super.key});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: context.s(225)),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.ink,
          borderRadius: BorderRadius.circular(context.s(18)),
          image: const DecorationImage(
            image: AssetImage('assets/photos/hero_home.png'),
            fit: BoxFit.cover,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [
                Colors.black.withValues(alpha: 0.88),
                Colors.black.withValues(alpha: 0.40),
                Colors.transparent,
              ],
              stops: const [0.0, 0.6, 1.0],
            ),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              context.s(20),
              context.s(54),
              context.s(20),
              context.s(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: context.s(8),
                    vertical: context.s(3),
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.brass,
                    borderRadius: BorderRadius.circular(context.s(4)),
                  ),
                  child: Text(
                    '12,400+ HOMES DELIVERED',
                    style: AppText.caption2.copyWith(
                      color: AppColors.white,
                      letterSpacing: 0.9,
                      fontWeight: FontWeight.w700,
                      fontSize: 9.5,
                    ),
                  ),
                ),
                SizedBox(height: context.s(6)),
                Text(
                  'Spaces crafted for living.',
                  style: AppText.title.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                  ),
                ),
                SizedBox(height: context.s(4)),
                Text(
                  'Kerala & Bangalore’s most trusted interior design partner.',
                  style: AppText.caption.copyWith(
                    color: AppColors.white.withValues(alpha: 0.92),
                  ),
                ),
                SizedBox(height: context.s(12)),
                Wrap(
                  spacing: context.s(10),
                  runSpacing: context.s(8),
                  children: [
                    InkWell(
                      onTap: () => context.push('/enquiry'),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: context.s(16),
                          vertical: context.s(9),
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(context.s(20)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              CupertinoIcons.sparkles,
                              size: context.s(13),
                              color: AppColors.ink,
                            ),
                            SizedBox(width: context.s(6)),
                            Text(
                              'Get a Free Quote',
                              style: AppText.caption.copyWith(
                                color: AppColors.ink,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: () => context.go('/showcase'),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: context.s(14),
                          vertical: context.s(9),
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.45),
                          ),
                          borderRadius: BorderRadius.circular(context.s(20)),
                        ),
                        child: Text(
                          'Our Work',
                          style: AppText.caption.copyWith(
                            color: AppColors.white,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class TrustGuaranteeBar extends StatelessWidget {
  const TrustGuaranteeBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.s(10),
        vertical: context.s(10),
      ),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(context.s(10)),
        border: Border.all(color: AppColors.line.withValues(alpha: 0.85)),
      ),
      child: Row(
        children: [
          const Expanded(
            child: _TrustItem(
              icon: CupertinoIcons.shield_fill,
              label: '10-Year Warranty',
            ),
          ),
          Container(
            height: context.s(16),
            width: 1,
            color: AppColors.line,
          ),
          const Expanded(
            child: _TrustItem(
              icon: CupertinoIcons.house_alt_fill,
              label: '12,400+ Homes',
            ),
          ),
          Container(
            height: context.s(16),
            width: 1,
            color: AppColors.line,
          ),
          const Expanded(
            child: _TrustItem(
              icon: CupertinoIcons.hammer_fill,
              label: 'Direct Factory',
            ),
          ),
        ],
      ),
    );
  }
}

class _TrustItem extends StatelessWidget {
  const _TrustItem({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: context.s(4)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: context.s(12), color: AppColors.brass),
          SizedBox(width: context.s(4)),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.caption2.copyWith(
                fontWeight: FontWeight.w600,
                fontSize: 10,
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class QuickExplorePills extends StatelessWidget {
  const QuickExplorePills({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _PillTile(
            icon: CupertinoIcons.chat_bubble_text,
            label: 'Free Quote',
            onTap: () => context.push('/enquiry'),
          ),
        ),
        SizedBox(width: context.s(8)),
        Expanded(
          child: _PillTile(
            icon: CupertinoIcons.photo,
            label: 'Homes',
            onTap: () => context.go('/showcase'),
          ),
        ),
        SizedBox(width: context.s(8)),
        Expanded(
          child: _PillTile(
            icon: CupertinoIcons.sparkles,
            label: 'Services',
            onTap: () => context.push('/services'),
          ),
        ),
        SizedBox(width: context.s(8)),
        Expanded(
          child: _PillTile(
            icon: CupertinoIcons.square_stack_3d_up,
            label: 'Finishes',
            onTap: () => context.push('/sales-kit'),
          ),
        ),
      ],
    );
  }
}

class _PillTile extends StatelessWidget {
  const _PillTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(context.s(12)),
      child: Container(
        padding: EdgeInsets.symmetric(
          vertical: context.s(12),
          horizontal: context.s(4),
        ),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(context.s(12)),
          border: Border.all(color: AppColors.line.withValues(alpha: 0.7)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: context.s(18), color: AppColors.ink),
            SizedBox(height: context.s(5)),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppText.caption2.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DesignOfferBanner extends StatelessWidget {
  const DesignOfferBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(context.s(16)),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(context.s(14)),
        border: Border.all(color: AppColors.brass.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Container(
            width: context.s(42),
            height: context.s(42),
            decoration: BoxDecoration(
              color: AppColors.brass.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              CupertinoIcons.sparkles,
              color: AppColors.brass,
              size: context.s(20),
            ),
          ),
          SizedBox(width: context.s(12)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'COMPLIMENTARY CONSULTATION',
                  style: AppText.caption2.copyWith(
                    color: AppColors.brass,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    fontSize: 9,
                  ),
                ),
                SizedBox(height: context.s(2)),
                FigText(
                  'Free 3D Layout & Estimate',
                  style: AppText.label.copyWith(fontWeight: FontWeight.w600),
                ),
                SizedBox(height: context.s(2)),
                const FigText(
                  'Review floor-plans with senior architects across Kerala & Bangalore.',
                  style: AppText.caption,
                  color: AppColors.muted,
                ),
              ],
            ),
          ),
          SizedBox(width: context.s(8)),
          InkWell(
            onTap: () => context.push('/enquiry'),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: context.s(12),
                vertical: context.s(8),
              ),
              decoration: BoxDecoration(
                color: AppColors.brass,
                borderRadius: BorderRadius.circular(context.s(8)),
              ),
              child: Text(
                'Book',
                style: AppText.caption2.copyWith(
                  color: AppColors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
