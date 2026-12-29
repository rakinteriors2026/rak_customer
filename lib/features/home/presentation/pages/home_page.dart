import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rak_customer/core/di/injection.dart';
import 'package:rak_customer/core/navigation/auth_return.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_spacing.dart';
import 'package:rak_customer/core/theme/app_text.dart';
import 'package:rak_customer/features/projects/domain/entities/interior_project.dart';
import 'package:rak_customer/features/projects/presentation/cubit/project_list_cubit.dart';
import 'package:rak_customer/shared/formatters/date_formatter.dart';
import 'package:rak_customer/shared/formatters/phone_formatter.dart';
import 'package:rak_customer/shared/widgets/app_error_state.dart';
import 'package:rak_customer/shared/widgets/app_loading.dart';
import 'package:rak_customer/shared/widgets/fig_text.dart';
import 'package:rak_customer/shared/widgets/rak_brand_header.dart';
import 'package:rak_customer/shared/widgets/rak_button.dart';
import 'package:rak_customer/shared/widgets/rak_hero_room.dart';
import 'package:rak_customer/shared/widgets/rak_page.dart';
import 'package:rak_customer/shared/widgets/rak_progress_bar.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.displayName, this.accountId});
  final String displayName;
  final String? accountId;

  void _back(BuildContext context) => context.canPop() ? context.pop() : context.go('/account');

  @override
  Widget build(BuildContext context) {
    if (accountId == null) {
      return RakPage(
        header: const RakBrandHeader(),
        onBack: () => _back(context),
        child: ListView(
          padding: context.figPagePadding,
          children: [
            const RakHeroRoom(art: RakHeroArt.welcome),
            SizedBox(height: context.s(AppSpacing.lg)),
            FigText('Your home.\nEvery step, closer.', style: AppText.heading.copyWith(fontSize: 18, color: AppColors.ink)),
            SizedBox(height: context.s(6)),
            FigText('Follow your interior project and find considered pieces for your space.', style: AppText.caption.copyWith(fontSize: 12), color: AppColors.muted),
            SizedBox(height: context.s(AppSpacing.lg)),
            RakButton(label: 'Sign in', onPressed: () => context.push(AuthReturn.loginLocation(from: '/projects/overview'))),
            SizedBox(height: context.s(AppSpacing.sm)),
            RakButton(label: 'Browse the shop', style: RakButtonStyle.secondary, onPressed: () => context.go('/shop')),
          ],
        ),
      );
    }
    return BlocProvider(
      create: (_) => sl<ProjectListCubit>()..load(accountId!),
      child: RakPage(
        title: 'Project home',
        subtitle: 'Progress, reviews and site photos',
        titleStyle: AppText.title.copyWith(fontSize: 16.5, fontWeight: FontWeight.w700),
        onBack: () => _back(context),
        child: BlocBuilder<ProjectListCubit, ProjectListState>(
          builder: (context, state) => switch (state) {
            ProjectListLoading() => const AppLoading(),
            ProjectListError(:final message) => AppErrorState(message: message, onRetry: () => context.read<ProjectListCubit>().load(accountId!)),
            ProjectListEmpty() => _EmptyHome(firstName: PhoneFormatter.firstName(displayName)),
            ProjectListLoaded(:final projects) => _ProjectHome(project: projects.first, firstName: PhoneFormatter.firstName(displayName)),
          },
        ),
      ),
    );
  }
}

class _EmptyHome extends StatelessWidget {
  const _EmptyHome({required this.firstName});
  final String firstName;

  @override
  Widget build(BuildContext context) => ListView(
    padding: context.figPagePadding,
    children: [
      FigText('Hi, $firstName.', style: AppText.title.copyWith(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.ink)),
      SizedBox(height: context.s(2)),
      FigText('Welcome to RAK.', style: AppText.caption.copyWith(fontSize: 12), color: AppColors.muted),
      SizedBox(height: context.s(AppSpacing.md)),
      const RakHeroRoom(art: RakHeroArt.home, editorial: true),
      SizedBox(height: context.s(AppSpacing.md)),
      FigText('No project linked yet', style: AppText.label.copyWith(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.ink)),
      SizedBox(height: context.s(4)),
      FigText('If you have a RAK project, contact us to verify the mobile number on record.', style: AppText.caption.copyWith(fontSize: 12), color: AppColors.muted),
      SizedBox(height: context.s(AppSpacing.md)),
      RakButton(label: 'How can we help?', onPressed: () => context.go('/support')),
      SizedBox(height: context.s(AppSpacing.sm)),
      RakButton(label: 'Browse the shop', style: RakButtonStyle.secondary, onPressed: () => context.go('/shop')),
      SizedBox(height: context.s(AppSpacing.lg)),
      FigText('Ideas for your next space', style: AppText.label.copyWith(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.ink)),
      SizedBox(height: context.s(4)),
      FigText('Explore our projects, finishes and materials.', style: AppText.caption.copyWith(fontSize: 12), color: AppColors.muted),
      SizedBox(height: context.s(AppSpacing.sm)),
      RakButton(label: 'Explore finishes & materials', style: RakButtonStyle.secondary, onPressed: () => context.push('/sales-kit')),
    ],
  );
}

class _ProjectHome extends StatelessWidget {
  const _ProjectHome({required this.project, required this.firstName});
  final InteriorProject project;
  final String firstName;

  @override
  Widget build(BuildContext context) {
    final progress = project.progressPercent;
    final handover = project.forecastHandoverAt ?? project.targetHandoverAt;
    return ListView(
      padding: context.figPagePadding,
      children: [
        FigText('Hi, $firstName.', style: AppText.title.copyWith(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.ink)),
        SizedBox(height: context.s(12)),
        Material(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(context.s(16)), side: const BorderSide(color: AppColors.line)),
          child: InkWell(
            onTap: () => context.go('/projects'),
            borderRadius: BorderRadius.circular(context.s(16)),
            child: Padding(
              padding: EdgeInsets.all(context.s(16)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            FigText('Your project', style: AppText.caption2.copyWith(fontSize: 10.5), color: AppColors.muted),
                            SizedBox(height: context.s(2)),
                            FigText(project.name, style: AppText.label.copyWith(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.ink)),
                          ],
                        ),
                      ),
                      Icon(CupertinoIcons.chevron_right, size: context.s(14), color: AppColors.subtle),
                    ],
                  ),
                  SizedBox(height: context.s(12)),
                  Row(
                    children: [
                      Expanded(child: FigText(project.phaseLabel, style: AppText.caption2.copyWith(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.brass))),
                      if (progress != null) FigText('$progress%', style: AppText.caption2.copyWith(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.ink)),
                    ],
                  ),
                  SizedBox(height: context.s(6)),
                  RakProgressBar(value: progress == null ? 0 : progress / 100, height: 6),
                  SizedBox(height: context.s(8)),
                  FigText(
                    handover == null ? 'Handover date not yet confirmed' : 'Est. handover · ${DateFormatter.displayShort(handover)}',
                    style: AppText.caption2.copyWith(fontSize: 10.5),
                    color: AppColors.muted,
                  ),
                ],
              ),
            ),
          ),
        ),
        SizedBox(height: context.s(18)),
        Container(
          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(context.s(16)), border: Border.all(color: AppColors.line)),
          child: Column(
            children: [
              _QuietLink(icon: CupertinoIcons.doc_text, title: 'Review waiting', detail: '1 quotation · 1 design', onTap: () => context.push('/projects/${project.id}/review', extra: project.name)),
              const Divider(height: 1, color: AppColors.line),
              _QuietLink(icon: CupertinoIcons.photo, title: 'Latest site update', detail: 'Your kitchen is taking shape', onTap: () => context.push('/projects/${project.id}/updates', extra: '/projects/overview')),
              const Divider(height: 1, color: AppColors.line),
              _QuietLink(icon: CupertinoIcons.bag, title: 'Shop furniture', detail: 'Pieces for your space', onTap: () => context.go('/shop')),
              const Divider(height: 1, color: AppColors.line),
              _QuietLink(icon: CupertinoIcons.lightbulb, title: 'Ideas & inspiration', detail: 'Projects, finishes and materials', onTap: () => context.push('/sales-kit')),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuietLink extends StatelessWidget {
  const _QuietLink({required this.icon, required this.title, required this.detail, required this.onTap});
  final IconData icon;
  final String title, detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: context.s(16), vertical: context.s(14)),
      child: Row(
        children: [
          Icon(icon, size: context.s(17), color: AppColors.brass),
          SizedBox(width: context.s(12)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FigText(title, style: AppText.caption.copyWith(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.ink)),
                SizedBox(height: context.s(2)),
                FigText(detail, style: AppText.caption2.copyWith(fontSize: 10.5), color: AppColors.muted),
              ],
            ),
          ),
          Icon(CupertinoIcons.chevron_right, size: context.s(14), color: AppColors.subtle),
        ],
      ),
    ),
  );
}
