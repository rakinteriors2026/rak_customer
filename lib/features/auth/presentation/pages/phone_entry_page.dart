import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rak_customer/core/config/api_config.dart';
import 'package:rak_customer/core/config/local_demo_config.dart';
import 'package:rak_customer/core/navigation/auth_return.dart';
import 'package:rak_customer/core/di/injection.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_spacing.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_text.dart';
import 'package:rak_customer/features/auth/presentation/cubit/phone_entry_cubit.dart';
import 'package:rak_customer/shared/widgets/rak_brand_header.dart';
import 'package:rak_customer/shared/widgets/rak_button.dart';
import 'package:rak_customer/shared/widgets/rak_hero_room.dart';
import 'package:rak_customer/shared/widgets/rak_page.dart';
import 'package:rak_customer/shared/widgets/rak_text_field.dart';
import 'package:rak_customer/shared/widgets/rak_toast.dart';

class PhoneEntryPage extends StatelessWidget {
  const PhoneEntryPage({super.key});

  @override
  Widget build(BuildContext context) {
    if (!ApiConfig.useRemoteApi && !LocalDemoConfig.demoModeEnabled) {
      return const _SignInUnavailableView();
    }
    return BlocProvider(
      create: (_) => sl<PhoneEntryCubit>(),
      child: const _PhoneEntryView(),
    );
  }
}

class _SignInUnavailableView extends StatelessWidget {
  const _SignInUnavailableView();

  @override
  Widget build(BuildContext context) {
    final from = AuthReturn.readFrom(GoRouterState.of(context).uri);
    return RakPage(
      onBack: from == null
          ? null
          : () => context.go(AuthReturn.cancelDestination(from)),
      header: const RakBrandHeader(),
      child: ListView(
        padding: context.figPagePadding,
        children: [
          const RakHeroRoom(art: RakHeroArt.welcome),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Sign-in is unavailable',
            style: Theme.of(context).textTheme.displaySmall,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'This build is not configured for sign-in yet. '
            'You can still explore the shop.',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: AppSpacing.md),
          RakButton(
            label: 'Explore the shop',
            onPressed: () => context.go('/shop'),
          ),
        ],
      ),
    );
  }
}

class _PhoneEntryView extends StatefulWidget {
  const _PhoneEntryView();

  @override
  State<_PhoneEntryView> createState() => _PhoneEntryViewState();
}

class _PhoneEntryViewState extends State<_PhoneEntryView> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  late final TapGestureRecognizer _termsTap;
  late final TapGestureRecognizer _privacyTap;

  @override
  void initState() {
    super.initState();
    _termsTap = TapGestureRecognizer()..onTap = () => context.push('/terms');
    _privacyTap = TapGestureRecognizer()
      ..onTap = () => context.push('/privacy');
  }

  @override
  void dispose() {
    _termsTap.dispose();
    _privacyTap.dispose();
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _submitPhone(BuildContext context) {
    final digits = _controller.text.trim();
    context.read<PhoneEntryCubit>().submit(digits.isEmpty ? '' : '+91$digits');
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PhoneEntryCubit, PhoneEntryState>(
      listener: (context, state) {
        if (state is PhoneEntrySuccess) {
          RakToast.success(context, 'Verification code sent.');
          final from = AuthReturn.readFrom(GoRouterState.of(context).uri);
          context.push(
            AuthReturn.otpLocation(from: from),
            extra: state.challenge,
          );
        } else if (state is PhoneEntryIdle && state.error != null) {
          RakToast.error(context, state.error!);
        }
      },
      builder: (context, state) {
        final submitting = state is PhoneEntrySubmitting;
        final error = state is PhoneEntryIdle ? state.error : null;
        final from = AuthReturn.readFrom(GoRouterState.of(context).uri);
        return RakPage(
          onBack: from == null
              ? null
              : () => context.go(AuthReturn.cancelDestination(from)),
          header: const RakBrandHeader(),
          child: ListView(
            padding: context.figPagePadding,
            children: [
              const RakHeroRoom(art: RakHeroArt.welcome),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Your home.\nEvery step, closer.',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Follow your interior project and find considered pieces for your space.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontSize: 13,
                  color: AppColors.muted,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Mobile number',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.xs),
              RakTextField(
                controller: _controller,
                focusNode: _focusNode,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                readOnly: submitting,
                maxLength: 10,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                hintText: '98765 43210',
                errorText: error,
                style: Theme.of(context).textTheme.bodyMedium,
                prefixIcon: Padding(
                  padding: const EdgeInsets.only(left: 14, right: 8),
                  child: Text(
                    '+91',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                prefixIconConstraints: const BoxConstraints(
                  minWidth: 0,
                  minHeight: 0,
                ),
                onSubmitted: submitting ? null : (_) => _submitPhone(context),
              ),
              const SizedBox(height: AppSpacing.md),
              RakButton(
                label: 'Send verification code',
                loading: submitting,
                onPressed: submitting ? null : () => _submitPhone(context),
              ),
              // const SizedBox(height: AppSpacing.sm),
              // RakButton(
              //   label: from == null ? 'Explore the shop' : 'Not now',
              //   style: RakButtonStyle.secondary,
              //   onPressed: () => context.go(
              //     from == null ? '/shop' : AuthReturn.cancelDestination(from),
              //   ),
              // ),
              const SizedBox(height: AppSpacing.lg),
              Text.rich(
                textAlign: TextAlign.center,
                TextSpan(
                  style: AppText.caption,
                  children: [
                    const TextSpan(text: 'By continuing, you agree to our '),
                    TextSpan(
                      text: 'Terms',
                      recognizer: _termsTap,
                      style: AppText.caption.copyWith(
                        color: AppColors.accent,
                        fontWeight: FontWeight.w600,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                    const TextSpan(text: ' and '),
                    TextSpan(
                      text: 'Privacy Policy',
                      recognizer: _privacyTap,
                      style: AppText.caption.copyWith(
                        color: AppColors.accent,
                        fontWeight: FontWeight.w600,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                    const TextSpan(text: '.'),
                  ],
                ),
              ),
              // const SizedBox(height: AppSpacing.lg),
              // Text(
              //   'Local demo · Code ${LocalDemoConfig.demoOtpCode} · '
              //   '${LocalDemoConfig.projectsAccountPhone} has projects · '
              //   '${LocalDemoConfig.buyerOnlyPhone} is shop only',
              //   style: Theme.of(context).textTheme.bodySmall,
              // ),
            ],
          ),
        );
      },
    );
  }
}
