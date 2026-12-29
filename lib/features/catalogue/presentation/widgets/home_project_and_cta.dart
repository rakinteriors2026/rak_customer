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
              style: AppText.label.copyWith(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
              color: AppColors.ink,
            ),
            SizedBox(height: context.s(10)),
            for (var i = 0; i < projects.length; i++) ...[
              _ProjectCard(project: projects[i]),
              if (i < projects.length - 1) SizedBox(height: context.s(12)),
            ],
            SizedBox(height: context.s(22)),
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
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(context.s(16)),
        side: const BorderSide(color: AppColors.line),
      ),
      child: InkWell(
        onTap: () => context.go('/projects'),
        borderRadius: BorderRadius.circular(context.s(16)),
        child: Padding(
          padding: EdgeInsets.all(context.s(16)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: context.s(36),
                    height: context.s(36),
                    decoration: BoxDecoration(
                      color: AppColors.soft,
                      borderRadius: BorderRadius.circular(context.s(10)),
                    ),
                    child: Icon(
                      CupertinoIcons.house_alt,
                      size: context.s(18),
                      color: AppColors.brass,
                    ),
                  ),
                  SizedBox(width: context.s(12)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FigText(
                          project.name,
                          style: AppText.caption.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                          color: AppColors.ink,
                        ),
                        SizedBox(height: context.s(3)),
                        Row(
                          children: [
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: context.s(7),
                                vertical: context.s(2),
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.soft,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                project.phaseLabel,
                                style: AppText.caption2.copyWith(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.brass,
                                ),
                              ),
                            ),
                            SizedBox(width: context.s(6)),
                            Flexible(
                              child: FigText(
                                project.siteLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.caption2.copyWith(fontSize: 10.5),
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: context.s(8)),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: context.s(10),
                      vertical: context.s(6),
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.canvas,
                      borderRadius: BorderRadius.circular(context.s(10)),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Track',
                          style: AppText.caption2.copyWith(
                            fontSize: 10.5,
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
                SizedBox(height: context.s(14)),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    FigText(
                      'Overall Progress',
                      style: AppText.caption2.copyWith(fontSize: 10.5),
                      color: AppColors.muted,
                    ),
                    FigText(
                      '$percent%',
                      style: AppText.caption2.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: context.s(6)),
                RakProgressBar(value: percent / 100, height: 6),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class ConsultationCard extends StatelessWidget {
  const ConsultationCard({super.key});

  static const _bgUrl =
      'https://images.unsplash.com/photo-1618221195710-dd6b41faaea6?auto=format&fit=crop&w=900&q=80';

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(context.s(16)),
      child: SizedBox(
        width: double.infinity,
        child: Stack(
          children: [
            Positioned.fill(
              child: Image.network(
                _bgUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const ColoredBox(color: AppColors.ink),
              ),
            ),
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      Color(0xF51C1917),
                      Color(0xDD1C1917),
                      Color(0x991C1917),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(context.s(20)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: context.s(10),
                      vertical: context.s(3.5),
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.brass,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'COMPLIMENTARY',
                      style: AppText.caption2.copyWith(
                        color: AppColors.white,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.9,
                        fontSize: 9,
                      ),
                    ),
                  ),
                  SizedBox(height: context.s(10)),
                  Text(
                    'Ready to design your home?',
                    style: AppText.title.copyWith(
                      fontSize: 16,
                      color: AppColors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: context.s(5)),
                  Text(
                    'Connect with our senior architects for an initial floor-plan review and tailored cost estimate.',
                    style: AppText.caption2.copyWith(
                      fontSize: 11.5,
                      height: 1.45,
                      color: AppColors.white.withValues(alpha: 0.85),
                    ),
                  ),
                  SizedBox(height: context.s(16)),
                  Row(
                    children: [
                      InkWell(
                        onTap: () => context.push('/support'),
                        borderRadius: BorderRadius.circular(context.s(10)),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: context.s(16),
                            vertical: context.s(10),
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(context.s(10)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Book Consultation',
                                style: AppText.caption2.copyWith(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.ink,
                                ),
                              ),
                              SizedBox(width: context.s(5)),
                              Icon(
                                CupertinoIcons.arrow_right,
                                size: context.s(12),
                                color: AppColors.ink,
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(width: context.s(12)),
                      InkWell(
                        onTap: () => context.push('/services'),
                        borderRadius: BorderRadius.circular(context.s(10)),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: context.s(6),
                            vertical: context.s(8),
                          ),
                          child: Text(
                            'Services',
                            style: AppText.caption2.copyWith(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: AppColors.white.withValues(alpha: 0.9),
                            ),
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
