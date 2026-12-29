import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_text.dart';
import 'package:rak_customer/shared/launch/external_action.dart';
import 'package:rak_customer/shared/widgets/fig_text.dart';
import 'package:rak_customer/shared/widgets/rak_button.dart';
import 'package:rak_customer/shared/widgets/rak_page.dart';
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

Future<void> _openOrNotify(BuildContext context, Future<bool> Function() launch) async {
  final opened = await launch();
  if (!opened && context.mounted) {
    RakToast.info(context, 'Could not open that app on this device. Please use the details shown.');
  }
}

class AboutUsPage extends StatelessWidget {
  const AboutUsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return RakPage(
      title: 'About RAK',
      subtitle: 'Spaces made around you.',
      titleStyle: AppText.title.copyWith(fontSize: 16.5, fontWeight: FontWeight.w700),
      onBack: () => context.pop(),
      child: ListView(
        padding: context.figPagePadding,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(context.s(18)),
            child: SizedBox(
              height: context.s(180),
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(
                    'https://images.unsplash.com/photo-1600607687939-ce8a6c25118c?auto=format&fit=crop&w=900&q=80',
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const ColoredBox(color: AppColors.ink),
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [Color(0xE61C1917), Color(0x441C1917)],
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.all(context.s(16)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: context.s(9), vertical: context.s(3.5)),
                          decoration: BoxDecoration(color: AppColors.brass, borderRadius: BorderRadius.circular(999)),
                          child: Text('CRAFTING HOMES SINCE 2011', style: AppText.caption2.copyWith(fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 0.7, color: AppColors.white)),
                        ),
                        SizedBox(height: context.s(8)),
                        Text('Thoughtful interiors. Personal to you.', style: AppText.title.copyWith(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.white)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: context.s(16)),
          Container(
            padding: EdgeInsets.all(context.s(16)),
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(context.s(16)), border: Border.all(color: AppColors.line)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FigText('From design to installation', style: AppText.label.copyWith(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.ink), color: AppColors.ink),
                SizedBox(height: context.s(6)),
                FigText(
                  'RAK Interiors creates customised spaces for homes, flats and villas across South India — modular kitchens, wardrobes, living rooms and bedrooms supported by an in-house manufacturing facility.',
                  style: AppText.caption.copyWith(fontSize: 12, height: 1.5),
                  color: AppColors.muted,
                ),
              ],
            ),
          ),
          SizedBox(height: context.s(18)),
          RakButton(label: 'Contact our team', onPressed: () => context.push('/account/customer-support')),
          SizedBox(height: context.s(10)),
          RakButton(
            label: 'Explore RAK Interiors',
            style: RakButtonStyle.secondary,
            onPressed: () => _openOrNotify(context, () => openWebsite(AccountContact.websiteUrl)),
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
    return RakPage(
      title: 'Customer support',
      subtitle: 'Choose how you would like to reach us.',
      titleStyle: AppText.title.copyWith(fontSize: 16.5, fontWeight: FontWeight.w700),
      onBack: () => context.pop(),
      child: ListView(
        padding: context.figPagePadding,
        children: [
          Container(
            padding: EdgeInsets.all(context.s(13)),
            decoration: BoxDecoration(color: AppColors.soft, borderRadius: BorderRadius.circular(context.s(12)), border: Border.all(color: AppColors.line)),
            child: Row(
              children: [
                Icon(CupertinoIcons.clock, size: context.s(15), color: AppColors.brass),
                SizedBox(width: context.s(10)),
                Expanded(child: FigText('Customer care · 9:30 AM – 5:30 PM', style: AppText.caption2.copyWith(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.ink), color: AppColors.ink)),
              ],
            ),
          ),
          SizedBox(height: context.s(12)),
          FigText(
            'Keep your work ID or project reference handy so the team can help you faster.',
            style: AppText.caption2.copyWith(fontSize: 11.5),
            color: AppColors.muted,
          ),
          SizedBox(height: context.s(16)),
          _ContactCard(
            icon: CupertinoIcons.headphones,
            title: 'Customer care',
            phone: AccountContact.carePhoneDisplay,
            email: AccountContact.careEmail,
          ),
          SizedBox(height: context.s(12)),
          _ContactCard(
            icon: CupertinoIcons.wrench,
            title: 'Product service & warranty',
            phone: AccountContact.servicePhoneDisplay,
            email: AccountContact.serviceEmail,
          ),
          SizedBox(height: context.s(18)),
          RakButton(label: 'Call customer care', onPressed: () => _openOrNotify(context, () => callPhoneNumber(AccountContact.carePhone))),
          SizedBox(height: context.s(10)),
          RakButton(label: 'Email customer care', style: RakButtonStyle.secondary, onPressed: () => _openOrNotify(context, () => emailAddress(AccountContact.careEmail))),
        ],
      ),
    );
  }
}

class _ContactCard extends StatelessWidget {
  const _ContactCard({required this.icon, required this.title, required this.phone, required this.email});
  final IconData icon;
  final String title, phone, email;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(context.s(15)),
    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(context.s(16)), border: Border.all(color: AppColors.line)),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: context.s(36),
          height: context.s(36),
          decoration: BoxDecoration(color: AppColors.soft, borderRadius: BorderRadius.circular(context.s(10))),
          child: Icon(icon, size: context.s(17), color: AppColors.brass),
        ),
        SizedBox(width: context.s(12)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FigText(title, style: AppText.caption.copyWith(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink), color: AppColors.ink),
              SizedBox(height: context.s(4)),
              FigText(phone, style: AppText.caption2.copyWith(fontSize: 11.5, fontWeight: FontWeight.w500, color: AppColors.ink), color: AppColors.ink),
              SizedBox(height: context.s(2)),
              FigText(email, style: AppText.caption2.copyWith(fontSize: 11), color: AppColors.muted),
            ],
          ),
        ),
      ],
    ),
  );
}
