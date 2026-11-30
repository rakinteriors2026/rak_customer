import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rak_customer/core/di/injection.dart';
import 'package:rak_customer/core/domain/entities/account.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_text.dart';
import 'package:rak_customer/features/projects/domain/entities/interior_project.dart';
import 'package:rak_customer/features/projects/presentation/cubit/project_list_cubit.dart';
import 'package:rak_customer/shared/widgets/fig_text.dart';
import 'package:rak_customer/shared/widgets/rak_progress_bar.dart';

class InteriorWorkSection extends StatelessWidget {
  const InteriorWorkSection({super.key, required this.accounts});

  final Stream<Account?> accounts;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Account?>(
      stream: accounts,
      builder: (context, snapshot) {
        final account = snapshot.data;
        if (account == null) return const SizedBox.shrink();
        return _InteriorProjects(
          key: ValueKey(account.id),
          accountId: account.id,
        );
      },
    );
  }
}

class _InteriorProjects extends StatefulWidget {
  const _InteriorProjects({super.key, required this.accountId});

  final String accountId;

  @override
  State<_InteriorProjects> createState() => _InteriorProjectsState();
}

class _InteriorProjectsState extends State<_InteriorProjects> {
  late final ProjectListCubit _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = sl<ProjectListCubit>()..load(widget.accountId);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProjectListCubit, ProjectListState>(
      bloc: _cubit,
      builder: (context, state) {
        if (state is! ProjectListLoaded || state.projects.isEmpty) {
          return const SizedBox.shrink();
        }
        final projects = state.projects;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FigText(
              'Your Interior Project',
              style: AppText.label.copyWith(fontSize: 15),
            ),
            SizedBox(height: context.s(10)),
            for (var i = 0; i < projects.length; i++) ...[
              _ProjectCard(project: projects[i]),
              if (i < projects.length - 1) SizedBox(height: context.s(12)),
            ],
            SizedBox(height: context.s(20)),
          ],
        );
      },
    );
  }
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({required this.project});

  final InteriorProject project;

  @override
  Widget build(BuildContext context) {
    final percent = project.progressPercent;
    return Container(
      padding: EdgeInsets.all(context.s(16)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(context.s(14)),
        border: Border.all(color: AppColors.line.withValues(alpha: 0.8)),
      ),
      child: InkWell(
        onTap: () => context.go('/projects'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FigText(
                        project.name,
                        style: AppText.label.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: context.s(2)),
                      FigText(
                        '${project.phaseLabel} · ${project.siteLabel}',
                        style: AppText.caption,
                        color: AppColors.muted,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: context.s(8),
                    vertical: context.s(4),
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.canvas,
                    borderRadius: BorderRadius.circular(context.s(6)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Track',
                        style: AppText.caption2.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                      SizedBox(width: context.s(2)),
                      Icon(
                        CupertinoIcons.chevron_right,
                        size: context.s(10),
                        color: AppColors.ink,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (percent != null) ...[
              SizedBox(height: context.s(12)),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  FigText(
                    'Overall Progress',
                    style: AppText.caption,
                    color: AppColors.muted,
                  ),
                  FigText(
                    '$percent%',
                    style: AppText.caption.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ),
              SizedBox(height: context.s(6)),
              RakProgressBar(value: percent / 100),
            ],
          ],
        ),
      ),
    );
  }
}

class ConsultationCard extends StatelessWidget {
  const ConsultationCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(context.s(18)),
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(context.s(16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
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
              'COMPLIMENTARY',
              style: AppText.caption2.copyWith(
                color: AppColors.white,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.8,
                fontSize: 9,
              ),
            ),
          ),
          SizedBox(height: context.s(8)),
          Text(
            'Ready to design your home?',
            style: AppText.title.copyWith(
              color: AppColors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: context.s(4)),
          Text(
            'Connect with our senior architects for an initial floor-plan review and tailored cost estimate.',
            style: AppText.caption.copyWith(
              color: AppColors.white.withValues(alpha: 0.85),
            ),
          ),
          SizedBox(height: context.s(14)),
          InkWell(
            onTap: () => context.push('/support'),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: context.s(18),
                vertical: context.s(10),
              ),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(context.s(8)),
              ),
              child: Text(
                'Book Consultation',
                style: AppText.caption.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
