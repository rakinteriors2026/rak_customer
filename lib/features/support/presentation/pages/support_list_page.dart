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
import 'package:rak_customer/features/support/domain/entities/support_query.dart';
import 'package:rak_customer/features/support/domain/usecases/create_support_query.dart';
import 'package:rak_customer/features/support/domain/usecases/get_support_contexts.dart';
import 'package:rak_customer/features/support/domain/usecases/get_support_queries.dart';
import 'package:rak_customer/features/support/presentation/cubit/create_query_cubit.dart';
import 'package:rak_customer/features/support/presentation/cubit/support_list_cubit.dart';
import 'package:rak_customer/features/support/presentation/widgets/support_ticket_card.dart';
import 'package:rak_customer/shared/widgets/app_error_state.dart';
import 'package:rak_customer/shared/widgets/app_loading.dart';
import 'package:rak_customer/shared/widgets/fig_text.dart';
import 'package:rak_customer/shared/widgets/rak_button.dart';
import 'package:rak_customer/shared/widgets/rak_page.dart';
import 'package:rak_customer/shared/widgets/rak_toast.dart';

class SupportListPage extends StatelessWidget {
  const SupportListPage({
    super.key,
    this.accountId,
    this.initialSubject,
    this.initialMessage,
  });

  final String? accountId;
  final String? initialSubject;
  final String? initialMessage;

  void _back(BuildContext context) =>
      context.canPop() ? context.pop() : context.go('/account');

  @override
  Widget build(BuildContext context) {
    if (accountId == null) {
      return RakPage(
        title: 'How can we help?',
        subtitle: 'Your RAK consultant is here for you.',
        onBack: () => _back(context),
        child: ListView(
          padding: context.figPagePadding,
          children: [
            const FigText(
              'Sign in to ask about a project or an order.',
              style: AppText.body,
              color: AppColors.muted,
            ),
            const SizedBox(height: AppSpacing.md),
            RakButton(
              label: 'Sign in',
              onPressed: () =>
                  context.push(AuthReturn.loginLocation(from: '/support')),
            ),
          ],
        ),
      );
    }
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => SupportListCubit(
            getSupportQueries: sl<GetSupportQueries>(),
            accountId: accountId!,
          )..load(),
        ),
        BlocProvider(
          create: (_) => CreateQueryCubit(
            getSupportContexts: sl<GetSupportContexts>(),
            createSupportQuery: sl<CreateSupportQuery>(),
            accountId: accountId!,
          )..load(),
        ),
      ],
      child: _SupportHub(
        initialSubject: initialSubject,
        initialMessage: initialMessage,
        onBack: () => _back(context),
      ),
    );
  }
}

class _SupportHub extends StatefulWidget {
  const _SupportHub({
    required this.onBack,
    this.initialSubject,
    this.initialMessage,
  });

  final VoidCallback onBack;
  final String? initialSubject;
  final String? initialMessage;

  @override
  State<_SupportHub> createState() => _SupportHubState();
}

class _SupportHubState extends State<_SupportHub> {
  late final TextEditingController _subject =
      TextEditingController(text: widget.initialSubject);
  late final TextEditingController _message =
      TextEditingController(text: widget.initialMessage);

  @override
  void dispose() {
    _subject.dispose();
    _message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<CreateQueryCubit, CreateQueryState>(
      listener: (context, state) {
        if (state is CreateQuerySuccess) {
          _subject.clear();
          _message.clear();
          context.read<CreateQueryCubit>().resetForm();
          context.read<SupportListCubit>().load(forceRefresh: true);
          RakToast.success(context, 'Question sent.');
        }
      },
      child: RakPage(
        title: 'How can we help?',
        subtitle: 'Your RAK consultant is here for you.',
        titleStyle: AppText.title.copyWith(
          fontSize: 16.5,
          fontWeight: FontWeight.w700,
        ),
        onBack: widget.onBack,
        child: BlocBuilder<CreateQueryCubit, CreateQueryState>(
          builder: (context, formState) => ListView(
            padding: context.figPagePadding,
            children: [
              Row(
                children: [
                  Container(
                    width: context.s(36),
                    height: context.s(36),
                    decoration: BoxDecoration(
                      color: AppColors.soft,
                      borderRadius: BorderRadius.circular(context.s(10)),
                    ),
                    child: Icon(
                      CupertinoIcons.chat_bubble_2_fill,
                      size: context.s(17),
                      color: AppColors.brass,
                    ),
                  ),
                  SizedBox(width: context.s(12)),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FigText(
                        'RAK Support',
                        style: AppText.label.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                        color: AppColors.ink,
                      ),
                      FigText(
                        'Ask your assigned consultant',
                        style: AppText.caption2.copyWith(fontSize: 11),
                        color: AppColors.muted,
                      ),
                    ],
                  ),
                ],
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
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: _form(context, formState),
                ),
              ),
              SizedBox(height: context.s(24)),
              BlocBuilder<SupportListCubit, SupportListState>(
                builder: (context, state) {
                  if (state is! SupportListLoaded || state.queries.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          FigText(
                            'Earlier questions',
                            style: AppText.label.copyWith(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                            color: AppColors.ink,
                          ),
                          SizedBox(width: context.s(8)),
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: context.s(8),
                              vertical: context.s(2),
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.soft,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${state.queries.length}',
                              style: AppText.caption2.copyWith(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppColors.brass,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: context.s(12)),
                      for (var i = 0; i < state.queries.length; i++) ...[
                        if (i > 0) SizedBox(height: context.s(12)),
                        SupportTicketCard(
                          query: state.queries[i],
                          onTap: () async {
                            await context.push('/support/${state.queries[i].id}');
                            if (context.mounted) {
                              context.read<SupportListCubit>().load();
                            }
                          },
                        ),
                      ],
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _form(BuildContext context, CreateQueryState state) {
    if (state is CreateQueryLoading) return const [AppLoading()];
    if (state is CreateQueryError) {
      return [AppErrorState(message: state.message, onRetry: () => context.read<CreateQueryCubit>().load())];
    }
    if (state is CreateQueryNoContext) {
      return const [FigText('A question needs a project or an order.', style: AppText.body, color: AppColors.muted)];
    }
    if (state is! CreateQueryReady) return const [];
    final submitting = state.submitting;
    final fieldStyle = AppText.body.fig(context);
    return [
      FigText(
        'Related to',
        style: AppText.caption.copyWith(fontWeight: FontWeight.w500),
        color: AppColors.ink,
      ),
      DropdownButtonHideUnderline(
        child: DropdownButton<SupportContextOption>(
          isExpanded: true,
          isDense: true,
          value: state.selected,
          style: fieldStyle.copyWith(color: AppColors.ink, fontSize: 13),
          icon: Icon(
            CupertinoIcons.chevron_down,
            size: context.s(14),
            color: AppColors.muted,
          ),
          items: [for (final option in state.contexts.options) DropdownMenuItem(value: option, child: Text(option.label))],
          onChanged: submitting ? null : (o) => o == null ? null : context.read<CreateQueryCubit>().select(o),
        ),
      ),
      const Divider(height: 1, color: AppColors.line),
      SizedBox(height: context.s(18)),
      FigText(
        'Subject',
        style: AppText.caption.copyWith(fontWeight: FontWeight.w500),
        color: AppColors.ink,
      ),
      TextField(
        controller: _subject,
        enabled: !submitting,
        style: fieldStyle.copyWith(fontSize: 13),
        cursorColor: AppColors.ink,
        decoration: supportLineDecoration(context, hint: 'Kitchen installation'),
      ),
      SizedBox(height: context.s(18)),
      FigText(
        'Question',
        style: AppText.caption.copyWith(fontWeight: FontWeight.w500),
        color: AppColors.ink,
      ),
      TextField(
        controller: _message,
        enabled: !submitting,
        minLines: 2,
        maxLines: 5,
        style: fieldStyle.copyWith(fontSize: 13),
        cursorColor: AppColors.ink,
        decoration: supportLineDecoration(
          context,
          hint: 'When will the countertop installation begin?',
        ),
      ),
      if (state.errorMessage != null) ...[
        SizedBox(height: context.s(12)),
        FigText(state.errorMessage!, style: AppText.caption, color: AppColors.error),
      ],
      SizedBox(height: context.s(22)),
      RakButton(
        label: submitting ? 'Sending…' : 'Send question',
        loading: submitting,
        onPressed: submitting
            ? null
            : () => context.read<CreateQueryCubit>().submit(
                subject: _subject.text,
                message: _message.text,
              ),
      ),
    ];
  }
}
