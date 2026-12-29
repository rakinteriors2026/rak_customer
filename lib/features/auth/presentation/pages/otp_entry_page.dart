import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:pinput/pinput.dart';
import 'package:rak_customer/core/di/injection.dart';
import 'package:rak_customer/core/domain/clock.dart';
import 'package:rak_customer/core/domain/entities/otp_challenge.dart';
import 'package:rak_customer/core/navigation/auth_return.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_text.dart';
import 'package:rak_customer/features/auth/domain/usecases/request_otp.dart';
import 'package:rak_customer/features/auth/domain/usecases/verify_otp.dart';
import 'package:rak_customer/features/auth/presentation/cubit/otp_entry_cubit.dart';
import 'package:rak_customer/features/auth/presentation/cubit/session_cubit.dart';
import 'package:rak_customer/shared/formatters/phone_formatter.dart';
import 'package:rak_customer/shared/widgets/rak_button.dart';
import 'package:rak_customer/shared/widgets/rak_page.dart';
import 'package:rak_customer/shared/widgets/rak_toast.dart';

class OtpEntryPage extends StatelessWidget {
  const OtpEntryPage({super.key, required this.challenge});
  final OtpChallenge challenge;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => OtpEntryCubit(
        challenge: challenge,
        verifyOtp: sl<VerifyOtp>(),
        requestOtp: sl<RequestOtp>(),
        clock: sl<Clock>(),
      ),
      child: const _OtpEntryView(),
    );
  }
}

class _OtpEntryView extends StatefulWidget {
  const _OtpEntryView();

  @override
  State<_OtpEntryView> createState() => _OtpEntryViewState();
}

class _OtpEntryViewState extends State<_OtpEntryView> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  String _timerLabel(Duration remaining) {
    final seconds = remaining.inSeconds;
    final mm = (seconds ~/ 60).toString().padLeft(2, '0');
    final ss = (seconds % 60).toString().padLeft(2, '0');
    return 'Resend code in $mm:$ss';
  }

  PinTheme _pinTheme(BuildContext context, {Color? borderColor, Color? fill}) {
    return PinTheme(
      width: context.s(46),
      height: context.s(50),
      textStyle: AppText.title.copyWith(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.ink),
      decoration: BoxDecoration(
        color: fill ?? AppColors.canvas,
        borderRadius: BorderRadius.circular(context.s(12)),
        border: Border.all(color: borderColor ?? AppColors.line),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<OtpEntryCubit, OtpEntryState>(
      listenWhen: (previous, current) {
        if (current is OtpEntrySuccess) return true;
        if (current is OtpEntryReady && current.error != null) {
          return (previous is OtpEntryReady ? previous.error : null) != current.error;
        }
        return false;
      },
      listener: (context, state) {
        if (state is OtpEntrySuccess) {
          RakToast.success(context, 'Signed in successfully.');
          context.read<SessionCubit>().signedIn(state.account);
          final from = AuthReturn.readFrom(GoRouterState.of(context).uri);
          context.go(from ?? '/home');
        } else if (state is OtpEntryReady && state.error != null) {
          RakToast.error(context, state.error!);
        }
      },
      buildWhen: (previous, current) {
        if (previous is OtpEntryReady && current is OtpEntryReady) {
          return previous.error != current.error ||
              previous.submitting != current.submitting ||
              previous.canResend != current.canResend ||
              previous.challenge.id != current.challenge.id;
        }
        return previous.runtimeType != current.runtimeType;
      },
      builder: (context, state) {
        if (state is! OtpEntryReady) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final from = AuthReturn.readFrom(GoRouterState.of(context).uri);
        final defaultPin = _pinTheme(context);
        return RakPage(
          title: 'Check your messages',
          subtitle: 'Secure sign-in',
          titleStyle: AppText.title.copyWith(fontSize: 16.5, fontWeight: FontWeight.w700),
          onBack: () => context.go(AuthReturn.loginLocation(from: from)),
          child: ListView(
            padding: context.figPagePadding,
            children: [
              Container(
                padding: EdgeInsets.all(context.s(18)),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(context.s(16)),
                  border: Border.all(color: AppColors.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text.rich(
                      TextSpan(
                        style: AppText.caption.copyWith(color: AppColors.muted),
                        children: [
                          const TextSpan(text: 'Enter the 6-digit code sent to '),
                          TextSpan(
                            text: PhoneFormatter.masked(state.challenge.phone),
                            style: AppText.caption.copyWith(color: AppColors.ink, fontWeight: FontWeight.w600),
                          ),
                          const TextSpan(text: '.'),
                        ],
                      ),
                    ),
                    SizedBox(height: context.s(16)),
                    Pinput(
                      length: 6,
                      controller: _controller,
                      focusNode: _focusNode,
                      readOnly: state.submitting,
                      defaultPinTheme: defaultPin,
                      focusedPinTheme: _pinTheme(context, borderColor: AppColors.brass, fill: AppColors.surface),
                      submittedPinTheme: _pinTheme(context, borderColor: AppColors.line, fill: AppColors.soft),
                      errorPinTheme: _pinTheme(context, borderColor: AppColors.error),
                      forceErrorState: state.error != null,
                      onCompleted: state.submitting ? null : context.read<OtpEntryCubit>().submit,
                      onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
                    ),
                    if (state.error != null) ...[
                      SizedBox(height: context.s(8)),
                      Text(state.error!, style: AppText.caption2.copyWith(color: AppColors.error)),
                    ],
                    SizedBox(height: context.s(14)),
                    BlocSelector<OtpEntryCubit, OtpEntryState, Duration>(
                      selector: (s) => s is OtpEntryReady ? s.resendIn : Duration.zero,
                      builder: (context, resendIn) {
                        final canResend = resendIn <= Duration.zero;
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              canResend ? "Didn't receive a code?" : _timerLabel(resendIn),
                              style: AppText.caption2.copyWith(color: AppColors.subtle),
                            ),
                            if (canResend)
                              InkWell(
                                onTap: () => context.read<OtpEntryCubit>().resend(),
                                child: Text(
                                  'Resend code',
                                  style: AppText.caption2.copyWith(color: AppColors.brass, fontWeight: FontWeight.w700),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                    SizedBox(height: context.s(18)),
                    RakButton(
                      label: 'Continue',
                      loading: state.submitting,
                      onPressed: state.submitting ? null : () => context.read<OtpEntryCubit>().submit(_controller.text),
                    ),
                    SizedBox(height: context.s(10)),
                    RakButton(
                      label: 'Change mobile number',
                      style: RakButtonStyle.secondary,
                      onPressed: () => context.go(AuthReturn.loginLocation(from: from)),
                    ),
                  ],
                ),
              ),
              SizedBox(height: context.s(16)),
              Container(
                padding: EdgeInsets.all(context.s(12)),
                decoration: BoxDecoration(
                  color: AppColors.soft.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(context.s(12)),
                  border: Border.all(color: AppColors.line),
                ),
                child: Row(
                  children: [
                    Icon(Icons.shield_outlined, size: context.s(15), color: AppColors.brass),
                    SizedBox(width: context.s(10)),
                    Expanded(
                      child: Text(
                        'Your projects are linked securely to your account.',
                        style: AppText.caption2.copyWith(color: AppColors.muted),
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
