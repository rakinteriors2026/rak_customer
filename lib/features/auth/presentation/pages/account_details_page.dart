import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rak_customer/core/di/injection.dart';
import 'package:rak_customer/core/domain/entities/account.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_spacing.dart';
import 'package:rak_customer/core/theme/app_text.dart';
import 'package:rak_customer/features/auth/domain/usecases/update_profile.dart';
import 'package:rak_customer/features/auth/presentation/cubit/session_cubit.dart';
import 'package:rak_customer/shared/widgets/fig_text.dart';
import 'package:rak_customer/shared/widgets/rak_button.dart';
import 'package:rak_customer/shared/widgets/rak_page.dart';
import 'package:rak_customer/shared/widgets/rak_text_field.dart';
import 'package:rak_customer/shared/widgets/rak_toast.dart';

class AccountDetailsPage extends StatelessWidget {
  const AccountDetailsPage({super.key});

  Future<void> _editProfile(BuildContext context, Account account) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: AppColors.canvas,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _EditProfileSheet(
        account: account,
        sessionCubit: context.read<SessionCubit>(),
        hostContext: context,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SessionCubit, SessionState>(
      builder: (context, state) {
        if (state is! SessionAuthenticated) {
          return RakPage(
            title: 'Account details',
            subtitle: 'Profile information',
            titleStyle: AppText.title.copyWith(fontSize: 16.5, fontWeight: FontWeight.w700),
            onBack: () => context.pop(),
            child: const SizedBox.shrink(),
          );
        }
        final account = state.account;
        final initial = account.displayName.trim().isNotEmpty ? account.displayName.trim()[0].toUpperCase() : 'R';
        final profileRows = <(String, String)>[
          ('Name', account.displayName),
          if (account.userName != null) ('Username', account.userName!),
          ('Mobile', account.phone),
          if (account.email != null) ('Email', account.email!),
        ];
        final projectRows = <(String, String)>[
          if (account.admissionId != null) ('Admission ID', account.admissionId!),
          if (account.enquiryRefNo != null) ('Enquiry Ref', account.enquiryRefNo!),
          if (account.projectStatus != null) ('Project status', account.projectStatus!),
        ];

        return RakPage(
          title: 'Account details',
          subtitle: account.displayName,
          titleStyle: AppText.title.copyWith(fontSize: 16.5, fontWeight: FontWeight.w700),
          onBack: () => context.pop(),
          child: ListView(
            padding: context.figPagePadding,
            children: [
              Container(
                padding: EdgeInsets.all(context.s(16)),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(context.s(16)),
                  border: Border.all(color: AppColors.line),
                ),
                child: Row(
                  children: [
                    Container(
                      width: context.s(48),
                      height: context.s(48),
                      decoration: const BoxDecoration(color: AppColors.soft, shape: BoxShape.circle),
                      alignment: Alignment.center,
                      child: Text(initial, style: AppText.title.copyWith(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.brass)),
                    ),
                    SizedBox(width: context.s(14)),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FigText(account.displayName, style: AppText.label.copyWith(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.ink), color: AppColors.ink),
                          SizedBox(height: context.s(4)),
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: context.s(8), vertical: context.s(2.5)),
                            decoration: BoxDecoration(
                              color: AppColors.successBg,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: AppColors.successBorder),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(CupertinoIcons.checkmark_seal_fill, size: context.s(11), color: AppColors.success),
                                SizedBox(width: context.s(4)),
                                Text('Verified RAK profile', style: AppText.caption2.copyWith(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.success)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: context.s(18)),
              _SectionCard(heading: 'Profile', rows: profileRows),
              if (projectRows.isNotEmpty) ...[
                SizedBox(height: context.s(18)),
                _SectionCard(heading: 'Project reference', rows: projectRows),
              ],
              SizedBox(height: context.s(22)),
              RakButton(
                label: 'Edit profile',
                onPressed: () => _editProfile(context, account),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.heading, required this.rows});
  final String heading;
  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: EdgeInsets.only(left: context.s(2), bottom: context.s(8)),
        child: FigText(heading, style: AppText.caption2.copyWith(fontSize: 11, fontWeight: FontWeight.w600), color: AppColors.muted),
      ),
      Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(context.s(16)),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) const Divider(height: 1, color: AppColors.line),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: context.s(16), vertical: context.s(13)),
                child: Row(
                  children: [
                    Expanded(flex: 2, child: FigText(rows[i].$1, style: AppText.caption2.copyWith(fontSize: 11.5), color: AppColors.muted)),
                    Expanded(flex: 3, child: FigText(rows[i].$2, textAlign: TextAlign.right, style: AppText.caption.copyWith(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.ink), color: AppColors.ink)),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    ],
  );
}

class _EditProfileSheet extends StatefulWidget {
  const _EditProfileSheet({
    required this.account,
    required this.sessionCubit,
    required this.hostContext,
  });

  final Account account;
  final SessionCubit sessionCubit;
  final BuildContext hostContext;

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  late final TextEditingController _nameController = TextEditingController(text: widget.account.displayName);
  late final TextEditingController _emailController = TextEditingController(text: widget.account.email ?? '');
  String? _errorText;
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final newName = _nameController.text.trim();
    final newEmail = _emailController.text.trim();
    setState(() {
      _saving = true;
      _errorText = null;
    });
    final result = await sl<UpdateProfile>()(
      displayName: newName != widget.account.displayName ? newName : null,
      email: newEmail != (widget.account.email ?? '') ? newEmail : null,
    );
    if (!mounted) return;
    result.fold(
      onSuccess: (updated) {
        widget.sessionCubit.updateAccount(updated);
        Navigator.of(context).pop();
        if (widget.hostContext.mounted) {
          RakToast.show(widget.hostContext, message: 'Profile updated.');
        }
      },
      onFailure: (failure) => setState(() {
        _saving = false;
        _errorText = failure.message;
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(color: AppColors.line, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              Text('Edit profile', style: AppText.title.copyWith(fontSize: 16.5, fontWeight: FontWeight.w700)),
              const SizedBox(height: AppSpacing.md),
              RakTextField(controller: _nameController, label: 'Display name', hintText: 'Your name'),
              const SizedBox(height: AppSpacing.md),
              RakTextField(controller: _emailController, label: 'Email', hintText: 'name@example.com', keyboardType: TextInputType.emailAddress),
              if (_errorText != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(_errorText!, style: AppText.caption2.copyWith(color: AppColors.error)),
              ],
              const SizedBox(height: AppSpacing.lg),
              RakButton(label: _saving ? 'Saving…' : 'Save changes', loading: _saving, onPressed: _saving ? null : _save),
            ],
          ),
        ),
      ),
    );
  }
}
