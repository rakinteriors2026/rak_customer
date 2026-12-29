import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rak_customer/core/config/api_config.dart';
import 'package:rak_customer/core/config/local_demo_config.dart';
import 'package:rak_customer/core/di/injection.dart';
import 'package:rak_customer/core/navigation/auth_return.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_spacing.dart';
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
      onBack: from == null ? null : () => context.go(AuthReturn.cancelDestination(from)),
      header: const RakBrandHeader(),
      child: ListView(
        padding: context.figPagePadding,
        children: [
          const RakHeroRoom(art: RakHeroArt.welcome),
          const SizedBox(height: AppSpacing.md),
          Text('Sign-in is unavailable', style: AppText.title.copyWith(fontSize: 16.5)),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'This build is not configured for sign-in yet. You can still explore the shop.',
            style: AppText.caption.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: AppSpacing.md),
          RakButton(label: 'Explore the shop', onPressed: () => context.go('/shop')),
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
  late final TapGestureRecognizer _termsTap = TapGestureRecognizer()..onTap = () => context.push('/terms');
  late final TapGestureRecognizer _privacyTap = TapGestureRecognizer()..onTap = () => context.push('/privacy');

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
          context.push(AuthReturn.otpLocation(from: from), extra: state.challenge);
        } else if (state is PhoneEntryIdle && state.error != null) {
          RakToast.error(context, state.error!);
        }
      },
      builder: (context, state) {
        final submitting = state is PhoneEntrySubmitting;
        final error = state is PhoneEntryIdle ? state.error : null;
        final from = AuthReturn.readFrom(GoRouterState.of(context).uri);
        return RakPage(
          onBack: from == null ? null : () => context.go(AuthReturn.cancelDestination(from)),
          header: const RakBrandHeader(),
          child: ListView(
            padding: context.figPagePadding,
            children: [
              _HeroBanner(),
              SizedBox(height: context.s(20)),
              Text('Your home. Every step, closer.', style: AppText.title.copyWith(fontSize: 16.5, fontWeight: FontWeight.w700)),
              SizedBox(height: context.s(4)),
              Text(
                'Follow your interior project and find considered pieces for your space.',
                style: AppText.caption.copyWith(color: AppColors.muted),
              ),
              SizedBox(height: context.s(18)),
              Text('Mobile number', style: AppText.caption.copyWith(fontWeight: FontWeight.w600, color: AppColors.ink)),
              SizedBox(height: context.s(8)),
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
                style: AppText.body.copyWith(fontWeight: FontWeight.w500),
                prefixIcon: Padding(
                  padding: const EdgeInsets.only(left: 16, right: 10),
                  child: Text('+91', style: AppText.body.copyWith(fontWeight: FontWeight.w600, color: AppColors.ink)),
                ),
                prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
                onSubmitted: submitting ? null : (_) => _submitPhone(context),
              ),
              SizedBox(height: context.s(16)),
              RakButton(
                label: 'Send verification code',
                loading: submitting,
                onPressed: submitting ? null : () => _submitPhone(context),
              ),
              SizedBox(height: context.s(18)),
              Container(
                padding: EdgeInsets.all(context.s(12)),
                decoration: BoxDecoration(
                  color: AppColors.soft.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(context.s(12)),
                  border: Border.all(color: AppColors.line),
                ),
                child: Row(
                  children: [
                    Icon(Icons.verified_user_outlined, size: context.s(15), color: AppColors.brass),
                    SizedBox(width: context.s(10)),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          style: AppText.caption2.copyWith(color: AppColors.muted),
                          children: [
                            const TextSpan(text: 'By continuing, you agree to our '),
                            TextSpan(
                              text: 'Terms',
                              recognizer: _termsTap,
                              style: AppText.caption2.copyWith(
                                color: AppColors.ink,
                                fontWeight: FontWeight.w600,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                            const TextSpan(text: ' and '),
                            TextSpan(
                              text: 'Privacy Policy',
                              recognizer: _privacyTap,
                              style: AppText.caption2.copyWith(
                                color: AppColors.ink,
                                fontWeight: FontWeight.w600,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                            const TextSpan(text: '.'),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _HeroBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(context.s(16)),
      child: SizedBox(
        height: context.s(190),
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              'https://images.unsplash.com/photo-1600607687939-ce8a6c25118c?auto=format&fit=crop&w=900&q=80',
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const RakHeroRoom(art: RakHeroArt.welcome),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [Color(0x991C1917), Color(0x221C1917), Color(0x001C1917)],
                ),
              ),
            ),
            Positioned(
              left: context.s(14),
              bottom: context.s(14),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: context.s(10), vertical: context.s(4)),
                decoration: BoxDecoration(
                  color: AppColors.brass.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'WELCOME TO RAK',
                  style: AppText.caption2.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.9,
                    fontSize: 9.5,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
