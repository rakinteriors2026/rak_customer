import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_spacing.dart';
import 'package:rak_customer/core/theme/app_text.dart';
import 'package:rak_customer/features/auth/presentation/cubit/session_cubit.dart';
import 'package:rak_customer/shared/widgets/rak_info_card.dart';
import 'package:rak_customer/shared/widgets/rak_page.dart';
import 'package:rak_customer/shared/widgets/rak_status_banner.dart';

class AccountDetailsPage extends StatelessWidget {
  const AccountDetailsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SessionCubit, SessionState>(
      builder: (context, state) {
        if (state is! SessionAuthenticated) {
          return RakPage(
            title: 'Account details',
            subtitle: 'Profile information',
            onBack: () => context.pop(),
            child: const SizedBox.shrink(),
          );
        }
        final account = state.account;
        final cardTitleStyle = AppText.label
            .fig(context)
            .copyWith(fontSize: 14, fontWeight: FontWeight.w600);
        final cardDetailStyle = AppText.caption
            .fig(context)
            .copyWith(fontSize: 12.5, color: AppColors.muted);
        return RakPage(
          title: 'Account details',
          subtitle: account.displayName,
          titleStyle: AppText.screenTitle.copyWith(fontSize: 17),
          onBack: () => context.pop(),
          child: ListView(
            padding: context.figPagePadding,
            children: [
              const RakStatusBanner(
                text: 'Verified RAK Interiors customer profile',
              ),
              const SizedBox(height: AppSpacing.md),
              RakInfoCard(
                title: 'Profile',
                titleStyle: cardTitleStyle,
                detailStyle: cardDetailStyle,
                detail: [
                  'Name: ${account.displayName}',
                  if (account.userName != null) 'Username: ${account.userName}',
                  'Mobile: ${account.phone}',
                  if (account.email != null) 'Email: ${account.email}',
                ].join('\n'),
              ),
              if (account.admissionId != null ||
                  account.enquiryRefNo != null ||
                  account.projectStatus != null) ...[
                const SizedBox(height: AppSpacing.sm),
                RakInfoCard(
                  title: 'Project reference',
                  titleStyle: cardTitleStyle,
                  detailStyle: cardDetailStyle,
                  detail: [
                    if (account.admissionId != null)
                      'Admission ID: ${account.admissionId}',
                    if (account.enquiryRefNo != null)
                      'Enquiry Ref: ${account.enquiryRefNo}',
                    if (account.projectStatus != null)
                      'Project status: ${account.projectStatus}',
                  ].join('\n'),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
