import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_spacing.dart';
import 'package:rak_customer/core/theme/app_text.dart';
import 'package:rak_customer/shared/launch/external_action.dart';
import 'package:rak_customer/shared/widgets/fig_text.dart';
import 'package:rak_customer/shared/widgets/rak_button.dart';
import 'package:rak_customer/shared/widgets/rak_info_card.dart';
import 'package:rak_customer/shared/widgets/rak_page.dart';
import 'package:rak_customer/shared/widgets/rak_status_banner.dart';
import 'package:rak_customer/shared/widgets/rak_toast.dart';
export 'package:rak_customer/features/auth/presentation/pages/account_delete_pages.dart';
export 'package:rak_customer/features/auth/presentation/pages/account_legal_pages.dart';

class AccountContact {
  static const carePhoneDisplay = '+91 99952 86060';
  static const carePhone = '+919995286060';
  static const careEmail = 'customersupport@rakinteriors.in';
  static const servicePhoneDisplay = '+91 95677 66644';
  static const servicePhone = '+919567766644';
  static const serviceEmail = 'services@rakinteriors.com';
  static const websiteUrl = 'https://rakinteriors.in';
}

Future<void> _openOrNotify(
  BuildContext context,
  Future<bool> Function() launch,
) async {
  final opened = await launch();
  if (!opened && context.mounted) {
    RakToast.info(
      context,
      'Could not open that app on this device. Please use the details shown.',
    );
  }
}

class AboutUsPage extends StatelessWidget {
  const AboutUsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cardTitleStyle = AppText.label
        .fig(context)
        .copyWith(fontSize: 13, fontWeight: FontWeight.w600);
    final cardDetailStyle = AppText.caption
        .fig(context)
        .copyWith(fontSize: 11.5, color: AppColors.muted);
    return RakPage(
      title: 'About RAK',
      subtitle: 'Spaces made around you.',
      titleStyle: AppText.screenTitle.copyWith(fontSize: 16),
      onBack: () => context.pop(),
      child: ListView(
        padding: context.figPagePadding,
        children: [
          const RakStatusBanner(text: 'CRAFTING HOMES SINCE 2011'),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Thoughtful interiors.\nPersonal to you.',
            style: AppText.screenTitle.fig(context).copyWith(fontSize: 15),
          ),
          const SizedBox(height: AppSpacing.sm),
          FigText(
            'RAK Interiors creates customised spaces for homes, flats and villas across South India.',
            style: AppText.body.copyWith(fontSize: 12),
            color: AppColors.muted,
          ),
          const SizedBox(height: AppSpacing.sm),
          RakInfoCard(
            title: 'From design to installation',
            detail:
                'Modular kitchens, wardrobes, living rooms and bedrooms, supported by an in-house manufacturing facility.',
            titleStyle: cardTitleStyle,
            detailStyle: cardDetailStyle,
          ),
          const SizedBox(height: AppSpacing.sm),
          RakButton(
            label: 'Contact our team',
            onPressed: () => context.push('/account/customer-support'),
          ),
          const SizedBox(height: AppSpacing.sm),
          RakButton(
            label: 'Explore RAK Interiors',
            style: RakButtonStyle.secondary,
            onPressed: () => _openOrNotify(
              context,
              () => openWebsite(AccountContact.websiteUrl),
            ),
          ),
        ],
      ),
    );
  }
}

class CustomerSupportPage extends StatelessWidget {
  const CustomerSupportPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cardTitleStyle = AppText.label
        .fig(context)
        .copyWith(fontSize: 14, fontWeight: FontWeight.w600);
    final cardDetailStyle = AppText.caption
        .fig(context)
        .copyWith(fontSize: 12, color: AppColors.muted);
    return RakPage(
      title: 'Customer support',
      subtitle: 'Choose how you would like to reach us.',
      titleStyle: AppText.screenTitle.copyWith(fontSize: 17),
      onBack: () => context.pop(),
      child: ListView(
        padding: context.figPagePadding,
        children: [
          const RakStatusBanner(text: 'Customer care · 9:30 AM – 5:30 PM'),
          const SizedBox(height: AppSpacing.sm),
          FigText(
            'Keep your work ID or project reference handy so the team can help you.',
            style: AppText.body.copyWith(fontSize: 13),
            color: AppColors.muted,
          ),
          const SizedBox(height: AppSpacing.sm),
          RakInfoCard(
            title: 'Customer care',
            detail:
                '${AccountContact.carePhoneDisplay}\n${AccountContact.careEmail}',
            titleStyle: cardTitleStyle,
            detailStyle: cardDetailStyle,
          ),
          const SizedBox(height: AppSpacing.sm),
          RakButton(
            label: 'Call customer care',
            onPressed: () => _openOrNotify(
              context,
              () => callPhoneNumber(AccountContact.carePhone),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          RakButton(
            label: 'Email customer care',
            style: RakButtonStyle.secondary,
            onPressed: () => _openOrNotify(
              context,
              () => emailAddress(AccountContact.careEmail),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          RakInfoCard(
            title: 'Product service & warranty',
            detail:
                '${AccountContact.servicePhoneDisplay}\n${AccountContact.serviceEmail}',
            titleStyle: cardTitleStyle,
            detailStyle: cardDetailStyle,
          ),
        ],
      ),
    );
  }
}
