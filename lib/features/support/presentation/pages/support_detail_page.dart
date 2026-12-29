import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rak_customer/app/router.dart';
import 'package:rak_customer/core/di/injection.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_text.dart';
import 'package:rak_customer/features/support/domain/entities/support_query.dart';
import 'package:rak_customer/features/support/domain/usecases/get_support_query.dart';
import 'package:rak_customer/features/support/domain/usecases/update_support_status.dart';
import 'package:rak_customer/features/support/presentation/cubit/support_detail_cubit.dart';
import 'package:rak_customer/shared/formatters/date_formatter.dart';
import 'package:rak_customer/shared/widgets/app_error_state.dart';
import 'package:rak_customer/shared/widgets/app_loading.dart';
import 'package:rak_customer/shared/widgets/fig_text.dart';
import 'package:rak_customer/shared/widgets/rak_button.dart';
import 'package:rak_customer/shared/widgets/rak_page.dart';
import 'package:rak_customer/shared/widgets/rak_toast.dart';

class SupportDetailPage extends StatelessWidget {
  const SupportDetailPage({
    super.key,
    required this.accountId,
    required this.queryId,
  });

  final String accountId;
  final String queryId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SupportDetailCubit(
        getSupportQuery: sl<GetSupportQuery>(),
        updateSupportStatus: sl<UpdateSupportStatus>(),
        accountId: accountId,
        queryId: queryId,
      )..load(),
      child: BlocBuilder<SupportDetailCubit, SupportDetailState>(
        builder: (context, state) {
          return switch (state) {
            SupportDetailLoading() => const RakPage(
              title: 'Your question',
              subtitle: 'Support thread',
              child: AppLoading(),
            ),
            SupportDetailError(:final message) => RakPage(
              title: 'Your question',
              subtitle: 'Support thread',
              onBack: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/support');
                }
              },
              child: AppErrorState(
                message: message,
                onRetry: () => context.read<SupportDetailCubit>().load(),
              ),
            ),
            SupportDetailLoaded(:final query) => _QuestionThread(query: query),
          };
        },
      ),
    );
  }
}

class _QuestionThread extends StatefulWidget {
  const _QuestionThread({required this.query});

  final SupportQuery query;

  @override
  State<_QuestionThread> createState() => _QuestionThreadState();
}

class _QuestionThreadState extends State<_QuestionThread> {
  bool _closing = false;

  @override
  Widget build(BuildContext context) {
    final query = widget.query;
    final reply = query.consultantReply;
    final statusLower = query.status.toLowerCase();
    final closed = statusLower == 'closed';
    final canClose = statusLower == 'replied';
    return RakPage(
      title: query.subject,
      subtitle:
          '${query.statusLabel} · ${DateFormatter.displayShort(query.createdAt)}',
      titleStyle: AppText.title.copyWith(
        fontSize: 16.5,
        fontWeight: FontWeight.w700,
      ),
      onBack: () {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/support');
        }
      },
      child: ListView(
        padding: context.figPagePadding,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: context.s(10),
                  vertical: context.s(4),
                ),
                decoration: BoxDecoration(
                  color: canClose
                      ? AppColors.successBg
                      : closed
                      ? AppColors.soft
                      : AppColors.soft,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: canClose
                        ? AppColors.successBorder
                        : AppColors.line,
                  ),
                ),
                child: FigText(
                  query.statusLabel.toUpperCase(),
                  style: AppText.caption2.copyWith(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: canClose
                        ? AppColors.success
                        : closed
                        ? AppColors.muted
                        : AppColors.brass,
                  ),
                  color: canClose
                      ? AppColors.success
                      : closed
                      ? AppColors.muted
                      : AppColors.brass,
                ),
              ),
              const Spacer(),
              FigText(
                'Ref ${query.id}',
                style: AppText.caption2.copyWith(fontSize: 10.5),
                color: AppColors.subtle,
              ),
            ],
          ),
          SizedBox(height: context.s(14)),
          Container(
            padding: EdgeInsets.all(context.s(16)),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFFFFFFF), Color(0xFFF9F4EC)],
              ),
              borderRadius: BorderRadius.circular(context.s(16)),
              border: Border.all(
                color: AppColors.brass.withValues(alpha: 0.28),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: context.s(26),
                      height: context.s(26),
                      decoration: BoxDecoration(
                        color: AppColors.soft,
                        borderRadius: BorderRadius.circular(context.s(8)),
                      ),
                      child: Icon(
                        CupertinoIcons.person_fill,
                        size: context.s(13),
                        color: AppColors.brass,
                      ),
                    ),
                    SizedBox(width: context.s(8)),
                    FigText(
                      'You · ${DateFormatter.displayShort(query.createdAt)}',
                      style: AppText.caption2.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.brass,
                      ),
                      color: AppColors.brass,
                    ),
                  ],
                ),
                SizedBox(height: context.s(10)),
                FigText(
                  query.message,
                  style: AppText.caption.copyWith(fontSize: 12.5, height: 1.5),
                  color: AppColors.ink,
                ),
              ],
            ),
          ),
          SizedBox(height: context.s(14)),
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
                Row(
                  children: [
                    Container(
                      width: context.s(26),
                      height: context.s(26),
                      decoration: BoxDecoration(
                        color: AppColors.soft,
                        borderRadius: BorderRadius.circular(context.s(8)),
                      ),
                      child: Icon(
                        CupertinoIcons.headphones,
                        size: context.s(13),
                        color: AppColors.brass,
                      ),
                    ),
                    SizedBox(width: context.s(8)),
                    FigText(
                      'RAK Support',
                      style: AppText.caption.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                      color: AppColors.ink,
                    ),
                  ],
                ),
                const Divider(height: 22, color: AppColors.line),
                if (query.replies.isNotEmpty)
                  for (var i = 0; i < query.replies.length; i++) ...[
                    if (i > 0) ...[
                      SizedBox(height: context.s(12)),
                      const Divider(height: 1, color: AppColors.line),
                      SizedBox(height: context.s(12)),
                    ],
                    FigText(
                      '${query.replies[i].authorName} · ${DateFormatter.displayShort(query.replies[i].createdAt)}',
                      style: AppText.caption2.copyWith(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                      ),
                      color: AppColors.subtle,
                    ),
                    SizedBox(height: context.s(4)),
                    FigText(
                      query.replies[i].message,
                      style: AppText.caption.copyWith(
                        fontSize: 12.5,
                        height: 1.45,
                      ),
                      color: AppColors.ink,
                    ),
                  ]
                else
                  FigText(
                    reply ?? 'Your consultant will reply in this thread.',
                    style: AppText.caption.copyWith(fontSize: 12.5, height: 1.45),
                    color: reply == null ? AppColors.muted : AppColors.ink,
                  ),
              ],
            ),
          ),
          if (closed) ...[
            SizedBox(height: context.s(14)),
            Container(
              padding: EdgeInsets.all(context.s(12)),
              decoration: BoxDecoration(
                color: AppColors.soft.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(context.s(12)),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                children: [
                  Icon(
                    CupertinoIcons.lock,
                    size: context.s(14),
                    color: AppColors.muted,
                  ),
                  SizedBox(width: context.s(8)),
                  FigText(
                    'This question is closed.',
                    style: AppText.caption2.copyWith(fontSize: 11.5),
                    color: AppColors.muted,
                  ),
                ],
              ),
            ),
          ],
          SizedBox(height: context.s(24)),
          if (canClose) ...[
            RakButton(
              label: _closing ? 'Closing…' : 'Close question',
              loading: _closing,
              onPressed: _closing
                  ? null
                  : () async {
                      setState(() => _closing = true);
                      final error = await context
                          .read<SupportDetailCubit>()
                          .mark('closed');
                      if (!context.mounted) return;
                      setState(() => _closing = false);
                      if (error != null) {
                        RakToast.error(context, error);
                      } else {
                        RakToast.success(context, 'Question closed.');
                      }
                    },
            ),
            SizedBox(height: context.s(10)),
          ],
          RakButton(
            label: 'Ask another question',
            style: canClose ? RakButtonStyle.plain : RakButtonStyle.primary,
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/support');
              }
            },
          ),
          SizedBox(height: context.s(2)),
          RakButton(
            label: 'Back to projects',
            style: RakButtonStyle.plain,
            onPressed: () {
              context.go('/projects');
              showcaseBranchNavigatorKey.currentState?.popUntil(
                (route) => route.isFirst,
              );
            },
          ),
        ],
      ),
    );
  }
}
