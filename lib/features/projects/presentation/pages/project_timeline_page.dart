import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rak_customer/core/di/injection.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_text.dart';
import 'package:rak_customer/features/projects/domain/entities/interior_project.dart';
import 'package:rak_customer/features/projects/presentation/cubit/project_detail_cubit.dart';
import 'package:rak_customer/shared/formatters/date_formatter.dart';
import 'package:rak_customer/shared/widgets/app_error_state.dart';
import 'package:rak_customer/shared/widgets/app_shimmer.dart';
import 'package:rak_customer/shared/widgets/fig_text.dart';
import 'package:rak_customer/shared/widgets/rak_page.dart';
import 'package:rak_customer/shared/widgets/rak_progress_bar.dart';

class ProjectTimelinePage extends StatelessWidget {
  const ProjectTimelinePage({
    super.key,
    required this.projectId,
    required this.accountId,
  });

  final String projectId;
  final String accountId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          sl<ProjectDetailCubit>()
            ..load(accountId: accountId, projectId: projectId),
      child: RakPage(
        title: 'Project timeline',
        subtitle: 'Milestones from plan to handover.',
        titleStyle: AppText.screenTitle.copyWith(fontSize: 17),
        onBack: () => context.go('/projects'),
        child: BlocBuilder<ProjectDetailCubit, ProjectDetailState>(
          builder: (context, state) {
            return switch (state) {
              ProjectDetailLoading() => const ShimmerListSkeleton(),
              ProjectDetailError(:final message) => AppErrorState(
                message: message,
                onRetry: () => context.read<ProjectDetailCubit>().load(
                  accountId: accountId,
                  projectId: projectId,
                ),
              ),
              ProjectDetailLoaded(:final project) => _TimelineBody(
                project: project,
              ),
            };
          },
        ),
      ),
    );
  }
}

class _TimelineBody extends StatelessWidget {
  const _TimelineBody({required this.project});
  final InteriorProject project;

  @override
  Widget build(BuildContext context) {
    final progress = project.progressPercent;
    final milestones = project.milestones;
    final done = milestones.where((milestone) => milestone.isCompleted).length;
    final current = progress == null
        ? -1
        : milestones.indexWhere((milestone) => !milestone.isCompleted);
    return ListView(
      padding: context.figPagePadding,
      children: [
        Container(
          padding: EdgeInsets.all(context.s(16)),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(context.s(16)),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (progress == null)
                FigText(
                  project.phaseLabel,
                  style: AppText.label.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                  color: AppColors.ink,
                )
              else ...[
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: context.s(9),
                        vertical: context.s(3),
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.soft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        project.phaseLabel.toUpperCase(),
                        style: AppText.caption2.copyWith(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                          color: AppColors.brass,
                        ),
                      ),
                    ),
                    const Spacer(),
                    FigText(
                      '$progress%',
                      style: AppText.heading.copyWith(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                      color: AppColors.ink,
                    ),
                  ],
                ),
                SizedBox(height: context.s(12)),
                RakProgressBar(value: progress / 100),
              ],
              SizedBox(height: context.s(10)),
              Row(
                children: [
                  Icon(
                    CupertinoIcons.checkmark_circle_fill,
                    size: context.s(13),
                    color: AppColors.brass,
                  ),
                  SizedBox(width: context.s(6)),
                  Flexible(
                    child: FigText(
                      milestones.isEmpty
                          ? 'No stages published yet.'
                          : progress == null
                          ? 'Progress has not been published.'
                          : '$done of ${milestones.length} stages complete',
                      style: AppText.caption2.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (milestones.isNotEmpty) ...[
          SizedBox(height: context.s(18)),
          Container(
            padding: EdgeInsets.all(context.s(16)),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(context.s(16)),
              border: Border.all(color: AppColors.line),
            ),
            child: Column(
              children: [
                for (var i = 0; i < milestones.length; i++)
                  _Stage(
                    milestone: milestones[i],
                    isFirst: i == 0,
                    isLast: i == milestones.length - 1,
                    isCurrent: i == current,
                  ),
              ],
            ),
          ),
        ],
        SizedBox(height: context.s(18)),
        Material(
          color: AppColors.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(context.s(16)),
            side: const BorderSide(color: AppColors.line),
          ),
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: context.s(14)),
                child: _QuietLink(
                  icon: CupertinoIcons.photo,
                  title: 'Photos from your site',
                  detail: 'Latest published visit',
                  onTap: () =>
                      context.push('/projects/${project.id}/updates'),
                ),
              ),
              const Divider(height: 1, color: AppColors.line),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: context.s(14)),
                child: _QuietLink(
                  icon: CupertinoIcons.chat_bubble,
                  title: 'Ask your consultant',
                  detail: 'A question about this timeline',
                  onTap: () =>
                      context.push('/support/new?projectId=${project.id}'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Stage extends StatelessWidget {
  const _Stage({
    required this.milestone,
    required this.isFirst,
    required this.isLast,
    required this.isCurrent,
  });

  final ProjectMilestone milestone;
  final bool isFirst;
  final bool isLast;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final done = milestone.isCompleted;
    final reached = done || isCurrent;
    final when = done
        ? milestone.completedAt ?? milestone.plannedAt
        : milestone.plannedAt;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: context.s(26),
            child: Column(
              children: [
                Container(
                  width: 2,
                  height: context.s(isCurrent ? 10 : 6),
                  color: isFirst
                      ? Colors.transparent
                      : done
                      ? AppColors.success
                      : reached
                      ? AppColors.brass
                      : AppColors.line,
                ),
                _Dot(done: done, current: isCurrent),
                Expanded(
                  child: Container(
                    width: 2,
                    color: isLast
                        ? Colors.transparent
                        : done
                        ? AppColors.success.withValues(alpha: 0.45)
                        : AppColors.line,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: context.s(12)),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : context.s(14)),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: context.s(12),
                  vertical: context.s(10),
                ),
                decoration: BoxDecoration(
                  color: isCurrent
                      ? AppColors.soft.withValues(alpha: 0.7)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(context.s(12)),
                  border: isCurrent
                      ? Border.all(
                          color: AppColors.brass.withValues(alpha: 0.35),
                        )
                      : null,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: FigText(
                            milestone.title,
                            style: AppText.caption.copyWith(
                              fontSize: 12.5,
                              fontWeight: isCurrent || done
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: reached ? AppColors.ink : AppColors.muted,
                            ),
                            color: reached ? AppColors.ink : AppColors.muted,
                          ),
                        ),
                        if (isCurrent)
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: context.s(8),
                              vertical: context.s(2.5),
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.brass,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'NOW',
                              style: AppText.caption2.copyWith(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: AppColors.white,
                              ),
                            ),
                          )
                        else if (done)
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: context.s(8),
                              vertical: context.s(2.5),
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.successBg,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'DONE',
                              style: AppText.caption2.copyWith(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: AppColors.success,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (when != null) ...[
                      SizedBox(height: context.s(3)),
                      Row(
                        children: [
                          Icon(
                            CupertinoIcons.calendar,
                            size: context.s(11),
                            color: AppColors.subtle,
                          ),
                          SizedBox(width: context.s(4)),
                          FigText(
                            DateFormatter.displayShort(when),
                            style: AppText.caption2.copyWith(fontSize: 10.5),
                            color: AppColors.muted,
                          ),
                        ],
                      ),
                    ],
                    if (milestone.note != null) ...[
                      SizedBox(height: context.s(5)),
                      FigText(
                        milestone.note!,
                        style: AppText.caption2.copyWith(
                          fontSize: 11.5,
                          height: 1.4,
                        ),
                        color: AppColors.muted,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.done, required this.current});

  final bool done;
  final bool current;

  @override
  Widget build(BuildContext context) {
    final size = context.s(22);
    if (done) {
      return Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.success,
        ),
        child: Icon(
          CupertinoIcons.checkmark,
          size: context.s(12),
          color: AppColors.white,
        ),
      );
    }
    if (current) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.soft,
          border: Border.all(color: AppColors.brass, width: 2),
        ),
        alignment: Alignment.center,
        child: Container(
          width: context.s(8),
          height: context.s(8),
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.brass,
          ),
        ),
      );
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.surface,
        border: Border.all(color: AppColors.line, width: 1.5),
      ),
    );
  }
}

class _QuietLink extends StatelessWidget {
  const _QuietLink({
    required this.icon,
    required this.title,
    required this.detail,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: context.s(13)),
        child: Row(
          children: [
            Container(
              width: context.s(32),
              height: context.s(32),
              decoration: BoxDecoration(
                color: AppColors.soft,
                borderRadius: BorderRadius.circular(context.s(9)),
              ),
              child: Icon(icon, size: context.s(16), color: AppColors.brass),
            ),
            SizedBox(width: context.s(12)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FigText(
                    title,
                    style: AppText.caption.copyWith(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                    color: AppColors.ink,
                  ),
                  SizedBox(height: context.s(1.5)),
                  FigText(
                    detail,
                    style: AppText.caption2.copyWith(fontSize: 10.5),
                    color: AppColors.muted,
                  ),
                ],
              ),
            ),
            Icon(
              CupertinoIcons.chevron_right,
              size: context.s(13),
              color: AppColors.subtle,
            ),
          ],
        ),
      ),
    );
  }
}
