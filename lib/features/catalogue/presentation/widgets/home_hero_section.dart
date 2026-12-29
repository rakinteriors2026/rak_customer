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
      padding: EdgeInsets.fromLTRB(context.s(24), context.s(context.figHeightConstrained ? 8 : 14), context.s(24), context.s(8)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: 'RAK ', style: AppText.label.copyWith(fontSize: 14.5, fontWeight: FontWeight.w700, letterSpacing: 1.6)),
                      TextSpan(text: 'INTERIORS', style: AppText.caption2.copyWith(fontSize: 11, fontWeight: FontWeight.w500, letterSpacing: 1.8, color: AppColors.muted)),
                    ],
                  ),
                ),
                SizedBox(height: context.s(5)),
                GestureDetector(
                  onTap: () => context.push('/shop/branch'),
                  child: BlocBuilder<ShopBranchCubit, ShopBranch>(
                    bloc: sl<ShopBranchCubit>(),
                    builder: (_, branch) => Container(
                      padding: EdgeInsets.symmetric(horizontal: context.s(10), vertical: context.s(3.5)),
                      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(999), border: Border.all(color: AppColors.line)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(CupertinoIcons.location_solid, size: context.s(10), color: AppColors.brass),
                          SizedBox(width: context.s(4)),
                          Flexible(child: Text('${branch.name} Showroom', maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.caption2.copyWith(fontSize: 10.5, fontWeight: FontWeight.w500, color: AppColors.ink))),
                          SizedBox(width: context.s(3)),
                          Icon(CupertinoIcons.chevron_down, size: context.s(9), color: AppColors.subtle),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => context.go('/account'),
            tooltip: 'Account',
            padding: EdgeInsets.zero,
            constraints: BoxConstraints.tight(Size.square(context.s(38))),
            icon: Container(
              width: context.s(36),
              height: context.s(36),
              decoration: BoxDecoration(color: AppColors.surface, shape: BoxShape.circle, border: Border.all(color: AppColors.line)),
              child: Icon(CupertinoIcons.person, size: context.s(17), color: AppColors.ink),
            ),
          ),
        ],
      ),
    );
  }
}

class EditorialHomeHero extends StatelessWidget {
  const EditorialHomeHero({super.key});
  static const _heroUrl = 'https://images.unsplash.com/photo-1600607687939-ce8a6c25118c?auto=format&fit=crop&w=900&q=80';

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(context.s(16)),
      child: SizedBox(
        width: double.infinity,
        height: context.s(226),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(_heroUrl, fit: BoxFit.cover, errorBuilder: (_, _, _) => Image.asset('assets/photos/hero_home.png', fit: BoxFit.cover)),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [Color(0xF5141210), Color(0xCC1C1917), Color(0x551C1917)],
                  stops: [0.0, 0.55, 1.0],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(context.s(18)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: context.s(9), vertical: context.s(3.5)),
                    decoration: BoxDecoration(color: AppColors.brass, borderRadius: BorderRadius.circular(999)),
                    child: Text('12,400+ HOMES DELIVERED', style: AppText.caption2.copyWith(color: AppColors.white, letterSpacing: 0.9, fontWeight: FontWeight.w600, fontSize: 9)),
                  ),
                  SizedBox(height: context.s(8)),
                  Text('Spaces crafted for living.', style: AppText.heading.copyWith(fontSize: 19, color: AppColors.white, fontWeight: FontWeight.w700, height: 1.15)),
                  SizedBox(height: context.s(4)),
                  Text("Kerala & Bangalore's trusted interior partner.", style: AppText.caption2.copyWith(fontSize: 11.5, color: AppColors.white.withValues(alpha: 0.92))),
                  SizedBox(height: context.s(12)),
                  Row(
                    children: [
                      InkWell(
                        onTap: () => context.push('/enquiry'),
                        borderRadius: BorderRadius.circular(context.s(10)),
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: context.s(14), vertical: context.s(9)),
                          decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(context.s(10))),
                          child: Text('Get a Free Quote', style: AppText.caption2.copyWith(fontSize: 11.5, color: AppColors.ink, fontWeight: FontWeight.w600)),
                        ),
                      ),
                      SizedBox(width: context.s(8)),
                      InkWell(
                        onTap: () => context.go('/showcase'),
                        borderRadius: BorderRadius.circular(context.s(10)),
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: context.s(12), vertical: context.s(9)),
                          decoration: BoxDecoration(color: AppColors.ink.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(context.s(10)), border: Border.all(color: Colors.white.withValues(alpha: 0.35))),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('Our Work', style: AppText.caption2.copyWith(fontSize: 11.5, color: AppColors.white, fontWeight: FontWeight.w500)),
                              SizedBox(width: context.s(3)),
                              Icon(CupertinoIcons.chevron_right, size: context.s(11), color: AppColors.white),
                            ],
                          ),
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

class TrustGuaranteeBar extends StatelessWidget {
  const TrustGuaranteeBar({super.key});
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: _TrustItem(icon: CupertinoIcons.shield_fill, label: '10-Yr Warranty')),
        SizedBox(width: context.s(8)),
        const Expanded(child: _TrustItem(icon: CupertinoIcons.house_alt_fill, label: '12,400+ Homes')),
        SizedBox(width: context.s(8)),
        const Expanded(child: _TrustItem(icon: CupertinoIcons.hammer_fill, label: 'Direct Factory')),
      ],
    );
  }
}

class _TrustItem extends StatelessWidget {
  const _TrustItem({required this.icon, required this.label});
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(horizontal: context.s(6), vertical: context.s(8)),
    decoration: BoxDecoration(
      color: AppColors.soft.withValues(alpha: 0.75),
      borderRadius: BorderRadius.circular(context.s(10)),
      border: Border.all(color: AppColors.line),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: context.s(11), color: AppColors.brass),
        SizedBox(width: context.s(4)),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.caption2.copyWith(
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
        ),
      ],
    ),
  );
}

class QuickExplorePills extends StatelessWidget {
  const QuickExplorePills({super.key});
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: _PillTile(icon: CupertinoIcons.chat_bubble_text, label: 'Free Quote', onTap: () => context.push('/enquiry'))),
        SizedBox(width: context.s(8)),
        Expanded(child: _PillTile(icon: CupertinoIcons.photo, label: 'Homes', onTap: () => context.go('/showcase'))),
        SizedBox(width: context.s(8)),
        Expanded(child: _PillTile(icon: CupertinoIcons.sparkles, label: 'Services', onTap: () => context.push('/services'))),
        SizedBox(width: context.s(8)),
        Expanded(child: _PillTile(icon: CupertinoIcons.square_stack_3d_up, label: 'Finishes', onTap: () => context.push('/sales-kit'))),
      ],
    );
  }
}

class _PillTile extends StatelessWidget {
  const _PillTile({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(context.s(14)),
    child: Container(
      padding: EdgeInsets.symmetric(vertical: context.s(12), horizontal: context.s(4)),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(context.s(14)), border: Border.all(color: AppColors.line)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: context.s(17), color: AppColors.brass),
          SizedBox(height: context.s(5)),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.caption2.copyWith(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.ink)),
        ],
      ),
    ),
  );
}

class DesignOfferBanner extends StatelessWidget {
  const DesignOfferBanner({super.key});
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: EdgeInsets.all(context.s(14)),
    decoration: BoxDecoration(color: AppColors.soft, borderRadius: BorderRadius.circular(context.s(16)), border: Border.all(color: AppColors.line)),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('COMPLIMENTARY CONSULTATION', style: AppText.caption2.copyWith(color: AppColors.brass, fontWeight: FontWeight.w700, letterSpacing: 0.9, fontSize: 9)),
              SizedBox(height: context.s(3)),
              FigText('Free 3D Layout & Estimate', style: AppText.label.copyWith(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink), color: AppColors.ink),
              SizedBox(height: context.s(2)),
              FigText('Review floor-plans with senior architects across Kerala & Bangalore.', style: AppText.caption2.copyWith(fontSize: 10.5), color: AppColors.muted),
            ],
          ),
        ),
        SizedBox(width: context.s(10)),
        InkWell(
          onTap: () => context.push('/enquiry'),
          borderRadius: BorderRadius.circular(context.s(10)),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: context.s(14), vertical: context.s(9)),
            decoration: BoxDecoration(color: AppColors.brass, borderRadius: BorderRadius.circular(context.s(10))),
            child: Text('Book', style: AppText.caption2.copyWith(fontSize: 11.5, color: AppColors.white, fontWeight: FontWeight.w600)),
          ),
        ),
      ],
    ),
  );
}
