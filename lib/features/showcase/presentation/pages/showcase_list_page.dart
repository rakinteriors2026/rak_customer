import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rak_customer/core/di/injection.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_text.dart';
import 'package:rak_customer/features/showcase/domain/entities/showcase_project.dart';
import 'package:rak_customer/features/showcase/presentation/cubit/showcase_list_cubit.dart';
import 'package:rak_customer/shared/widgets/app_error_state.dart';
import 'package:rak_customer/shared/widgets/app_loading.dart';
import 'package:rak_customer/shared/widgets/fig_text.dart';
import 'package:rak_customer/shared/widgets/rak_page.dart';

const _showcaseFallbacks = [
  'https://images.unsplash.com/photo-1600210492486-724fe5c67fb0?auto=format&fit=crop&w=900&q=80',
  'https://images.unsplash.com/photo-1618221195710-dd6b41faaea6?auto=format&fit=crop&w=900&q=80',
  'https://images.unsplash.com/photo-1600607687939-ce8a6c25118c?auto=format&fit=crop&w=900&q=80',
  'https://images.unsplash.com/photo-1616486338812-3dadae4b4ace?auto=format&fit=crop&w=900&q=80',
];

class ShowcaseListPage extends StatelessWidget {
  const ShowcaseListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: sl<ShowcaseListCubit>()..load(),
      child: const _ShowcaseListView(),
    );
  }
}

class _ShowcaseListView extends StatelessWidget {
  const _ShowcaseListView();

  @override
  Widget build(BuildContext context) {
    return RakPage(
      title: 'Inspiration',
      subtitle: 'Finished homes delivered by RAK',
      titleStyle: AppText.title.copyWith(fontSize: 17, fontWeight: FontWeight.w700),
      onBack: context.canPop() ? () => context.pop() : null,
      child: BlocBuilder<ShowcaseListCubit, ShowcaseListState>(
        builder: (context, state) => switch (state) {
          ShowcaseListLoading() => const AppLoading(),
          ShowcaseListError(:final message) => AppErrorState(
            message: message,
            onRetry: () => context.read<ShowcaseListCubit>().load(),
          ),
          ShowcaseListLoaded(:final projects) => _ShowcaseListBody(projects: projects),
        },
      ),
    );
  }
}

class _ShowcaseListBody extends StatelessWidget {
  const _ShowcaseListBody({required this.projects});
  final List<ShowcaseProject> projects;

  @override
  Widget build(BuildContext context) => ListView(
    padding: context.figPagePadding,
    children: [
      FigText(
        '${projects.length} homes, start to finish.',
        style: AppText.label.copyWith(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.ink),
        color: AppColors.ink,
      ),
      SizedBox(height: context.s(4)),
      FigText(
        'Real RAK projects across Kerala — tap any home to explore the story and the pieces inside.',
        style: AppText.caption2.copyWith(fontSize: 11.5),
        color: AppColors.muted,
      ),
      SizedBox(height: context.s(16)),
      for (var i = 0; i < projects.length; i++) ...[
        _ProjectCard(
          project: projects[i],
          fallbackUrl: _showcaseFallbacks[i % _showcaseFallbacks.length],
          onTap: () => context.go('/showcase/${projects[i].id}'),
        ),
        if (i < projects.length - 1) SizedBox(height: context.s(16)),
      ],
    ],
  );
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({required this.project, required this.fallbackUrl, required this.onTap});
  final ShowcaseProject project;
  final String fallbackUrl;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fallback = Image.network(
      fallbackUrl,
      height: context.s(180),
      width: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => ColoredBox(color: AppColors.soft, child: SizedBox(height: context.s(180), width: double.infinity)),
    );
    final src = project.coverAsset.trim();
    final photo = src.startsWith('http')
        ? Image.network(src, height: context.s(180), width: double.infinity, fit: BoxFit.cover, errorBuilder: (_, _, _) => fallback)
        : Image.asset(src, height: context.s(180), width: double.infinity, fit: BoxFit.cover, errorBuilder: (_, _, _) => fallback);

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
            Stack(
              children: [
                photo,
                Positioned(
                  left: context.s(12),
                  top: context.s(12),
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: context.s(9), vertical: context.s(3.5)),
                    decoration: BoxDecoration(
                      color: AppColors.surface.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      project.styleLabel.toUpperCase(),
                      style: AppText.caption2.copyWith(fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 0.6, color: AppColors.brass),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: EdgeInsets.all(context.s(14)),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FigText(
                          project.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.label.copyWith(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.ink),
                          color: AppColors.ink,
                        ),
                        SizedBox(height: context.s(4)),
                        Row(
                          children: [
                            Icon(CupertinoIcons.location_solid, size: context.s(11), color: AppColors.brass),
                            SizedBox(width: context.s(4)),
                            Flexible(
                              child: FigText(
                                '${project.locationLabel} · ${project.homeType}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.caption2.copyWith(fontSize: 11),
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Icon(CupertinoIcons.chevron_right, size: context.s(14), color: AppColors.subtle),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
