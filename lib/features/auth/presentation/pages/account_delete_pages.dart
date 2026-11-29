import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rak_customer/core/di/injection.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_spacing.dart';
import 'package:rak_customer/core/theme/app_text.dart';
import 'package:rak_customer/features/auth/domain/usecases/delete_account.dart';
import 'package:rak_customer/features/auth/domain/usecases/request_otp.dart';
import 'package:rak_customer/features/auth/presentation/cubit/confirm_account_deletion_cubit.dart';
import 'package:rak_customer/features/auth/presentation/cubit/session_cubit.dart';
import 'package:rak_customer/shared/formatters/otp_formatter.dart';
import 'package:rak_customer/shared/widgets/app_error_state.dart';
import 'package:rak_customer/shared/widgets/app_loading.dart';
import 'package:rak_customer/shared/widgets/fig_text.dart';
import 'package:rak_customer/shared/widgets/rak_button.dart';
import 'package:rak_customer/shared/widgets/rak_info_card.dart';
import 'package:rak_customer/shared/widgets/rak_page.dart';
import 'package:rak_customer/shared/widgets/rak_status_banner.dart';
import 'package:rak_customer/shared/widgets/rak_text_field.dart';
import 'package:rak_customer/shared/widgets/rak_toast.dart';

class DeleteAccountPage extends StatelessWidget {
  const DeleteAccountPage({super.key});

  @override
  Widget build(BuildContext context) {
    return RakPage(
      title: 'Delete account',
      subtitle: 'Review before you continue.',
      onBack: () => context.pop(),
      child: ListView(
        padding: context.figPagePadding,
        children: [
          const RakInfoCard(
            title: 'Before you delete',
            detail:
                'Deleting your account removes access to your profile, saved products and account history.',
          ),
          const SizedBox(height: AppSpacing.sm),
          FigText(
            'Download any documents you need before continuing. Account deletion is separate from cancelling an order or project.',
            style: AppText.body,
            color: AppColors.muted,
          ),
          const SizedBox(height: AppSpacing.sm),
          FigText(
            'Some transaction or project records may need to be retained. Contact support if you need details.',
            style: AppText.caption,
            color: AppColors.muted,
          ),
          const SizedBox(height: AppSpacing.sm),
          RakButton(
            label: 'Continue to verification',
            onPressed: () => context.push('/account/delete/confirm'),
          ),
          const SizedBox(height: AppSpacing.sm),
          RakButton(
            label: 'Keep my account',
            style: RakButtonStyle.secondary,
            onPressed: () => context.pop(),
          ),
          const SizedBox(height: AppSpacing.sm),
          RakButton(
            label: 'Questions? Contact support',
            style: RakButtonStyle.secondary,
            onPressed: () => context.push('/account/customer-support'),
          ),
        ],
      ),
    );
  }
}

class ConfirmAccountDeletionPage extends StatelessWidget {
  const ConfirmAccountDeletionPage({super.key, required this.phone});

  final String phone;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ConfirmAccountDeletionCubit(
        requestOtp: sl<RequestOtp>(),
        deleteAccount: sl<DeleteAccount>(),
        phone: phone,
      )..start(),
      child: const _ConfirmAccountDeletionView(),
    );
  }
}

class _ConfirmAccountDeletionView extends StatefulWidget {
  const _ConfirmAccountDeletionView();

  @override
  State<_ConfirmAccountDeletionView> createState() =>
      _ConfirmAccountDeletionViewState();
}

class _ConfirmAccountDeletionViewState
    extends State<_ConfirmAccountDeletionView> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<
      ConfirmAccountDeletionCubit,
      ConfirmAccountDeletionState
    >(
      listener: (context, state) {
        if (state is ConfirmAccountDeletionSuccess) {
          RakToast.success(context, 'Account deleted.');
          context.read<SessionCubit>().signOut();
          context.go('/login');
        } else if (state is ConfirmAccountDeletionReady && state.error != null) {
          RakToast.error(context, state.error!);
        }
      },
      builder: (context, state) {
        return RakPage(
          title: 'Confirm deletion',
          subtitle: 'Final verification step.',
          onBack: () => context.pop(),
          child: switch (state) {
            ConfirmAccountDeletionLoading() => const AppLoading(),
            ConfirmAccountDeletionError(:final message) => AppErrorState(
              message: message,
              onRetry: () => context.read<ConfirmAccountDeletionCubit>().start(),
            ),
            ConfirmAccountDeletionSuccess() => const AppLoading(),
            ConfirmAccountDeletionReady(
              :final submitting,
              :final canSubmit,
              :final error,
            ) =>
              ListView(
                padding: context.figPagePadding,
                children: [
                  const RakStatusBanner(
                    text: 'This action cannot be undone once completed.',
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  FigText('Verify your identity', style: AppText.title),
                  const SizedBox(height: AppSpacing.sm),
                  FigText(
                    'Use the verification code sent to your registered mobile number to confirm account deletion.',
                    style: AppText.body,
                    color: AppColors.muted,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  FigText('VERIFICATION CODE', style: AppText.caption),
                  const SizedBox(height: AppSpacing.xs),
                  RakTextField(
                    controller: _controller,
                    keyboardType: TextInputType.number,
                    enabled: !submitting,
                    inputFormatters: const [OtpInputFormatter()],
                    hintText: 'Enter 6-digit code',
                    errorText: error,
                    onChanged: context
                        .read<ConfirmAccountDeletionCubit>()
                        .updateCode,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  RakButton(
                    label: 'Verify & delete account',
                    loading: submitting,
                    onPressed: canSubmit
                        ? () => context
                              .read<ConfirmAccountDeletionCubit>()
                              .submit()
                        : null,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  RakButton(
                    label: 'Cancel and keep my account',
                    style: RakButtonStyle.secondary,
                    onPressed: submitting ? null : () => context.go('/account'),
                  ),
                ],
              ),
          },
        );
      },
    );
  }
}
