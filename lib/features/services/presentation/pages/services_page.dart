import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rak_customer/core/di/injection.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_text.dart';
import 'package:rak_customer/features/services/domain/entities/interior_service.dart';
import 'package:rak_customer/features/services/presentation/cubit/service_list_cubit.dart';
import 'package:rak_customer/shared/widgets/app_error_state.dart';
import 'package:rak_customer/shared/widgets/app_loading.dart';
import 'package:rak_customer/shared/widgets/fig_text.dart';
import 'package:rak_customer/shared/widgets/rak_page.dart';

const _serviceFallbacks = [
  'https://images.unsplash.com/photo-1618221195710-dd6b41faaea6?auto=format&fit=crop&w=900&q=80',
  'https://images.unsplash.com/photo-1600607687939-ce8a6c25118c?auto=format&fit=crop&w=900&q=80',
  'https://images.unsplash.com/photo-1615873968403-89e068629265?auto=format&fit=crop&w=900&q=80',
  'https://images.unsplash.com/photo-1600210492486-724fe5c67fb0?auto=format&fit=crop&w=900&q=80',
];

class ServicesPage extends StatelessWidget {
  const ServicesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: sl<ServiceListCubit>()..load(),
      child: const _ServicesView(),
    );
  }
}

class _ServicesView extends StatelessWidget {
  const _ServicesView();

  @override
  Widget build(BuildContext context) {
    return RakPage(
      title: 'Interior Expertise',
      subtitle: 'Turnkey RAK interior services',
      titleStyle: AppText.title.copyWith(fontSize: 16.5, fontWeight: FontWeight.w700),
      onBack: context.canPop() ? () => context.pop() : null,
      child: BlocBuilder<ServiceListCubit, ServiceListState>(
        builder: (context, state) => switch (state) {
          ServiceListLoading() => const AppLoading(),
          ServiceListError(:final message) => AppErrorState(
            message: message,
            onRetry: () => context.read<ServiceListCubit>().load(),
          ),
          ServiceListLoaded(:final services) => _ServicesBody(services: services),
        },
      ),
    );
  }
}

class _ServicesBody extends StatelessWidget {
  const _ServicesBody({required this.services});
  final List<InteriorService> services;

  @override
  Widget build(BuildContext context) => ListView(
    padding: context.figPagePadding,
    children: [
      FigText('End-to-end interiors, one team.', style: AppText.label.copyWith(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.ink), color: AppColors.ink),
      SizedBox(height: context.s(4)),
      FigText(
        'From the first consultation to the final styling — tap a service to see how it works.',
        style: AppText.caption2.copyWith(fontSize: 11.5),
        color: AppColors.muted,
      ),
      SizedBox(height: context.s(16)),
      for (var i = 0; i < services.length; i++) ...[
        _ServiceCard(
          service: services[i],
          fallbackUrl: _serviceFallbacks[i % _serviceFallbacks.length],
          onTap: () => context.push('/services/${services[i].id}'),
        ),
        if (i < services.length - 1) SizedBox(height: context.s(16)),
      ],
    ],
  );
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({required this.service, required this.fallbackUrl, required this.onTap});
  final InteriorService service;
  final String fallbackUrl;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fallback = Image.network(
      fallbackUrl,
      height: context.s(156),
      width: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => ColoredBox(color: AppColors.soft, child: SizedBox(height: context.s(156), width: double.infinity)),
    );
    final src = service.heroAsset.trim();
    final photo = src.startsWith('http')
        ? Image.network(src, height: context.s(156), width: double.infinity, fit: BoxFit.cover, errorBuilder: (_, _, _) => fallback)
        : Image.asset(src, height: context.s(156), width: double.infinity, fit: BoxFit.cover, errorBuilder: (_, _, _) => fallback);

    return Material(
      color: AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(context.s(16)),
        side: const BorderSide(color: AppColors.line),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            photo,
            Padding(
              padding: EdgeInsets.all(context.s(14)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: FigText(
                          service.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.label.copyWith(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.ink),
                          color: AppColors.ink,
                        ),
                      ),
                      Icon(CupertinoIcons.chevron_right, size: context.s(13), color: AppColors.subtle),
                    ],
                  ),
                  SizedBox(height: context.s(4)),
                  FigText(
                    service.summary,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption2.copyWith(fontSize: 11.5, height: 1.4),
                    color: AppColors.muted,
                  ),
                  SizedBox(height: context.s(12)),
                  Wrap(
                    spacing: context.s(8),
                    runSpacing: context.s(6),
                    children: [
                      _Chip(icon: CupertinoIcons.tag, label: service.startingPriceLabel),
                      _Chip(icon: CupertinoIcons.clock, label: service.durationLabel),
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

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(horizontal: context.s(10), vertical: context.s(5)),
    decoration: BoxDecoration(color: AppColors.soft, borderRadius: BorderRadius.circular(999)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: context.s(11), color: AppColors.brass),
        SizedBox(width: context.s(4)),
        FigText(label, style: AppText.caption2.copyWith(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppColors.ink), color: AppColors.ink),
      ],
    ),
  );
}
