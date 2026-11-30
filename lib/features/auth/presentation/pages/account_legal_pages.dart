import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_spacing.dart';
import 'package:rak_customer/shared/widgets/rak_button.dart';
import 'package:rak_customer/shared/widgets/rak_info_card.dart';
import 'package:rak_customer/shared/widgets/rak_page.dart';
import 'package:rak_customer/shared/widgets/rak_status_banner.dart';
TextStyle? _legalTitleStyle(BuildContext context) =>
    Theme.of(context).textTheme.titleSmall;

TextStyle? _legalDetailStyle(BuildContext context) => Theme.of(
  context,
).textTheme.bodyMedium?.copyWith(fontSize: 12.5, color: AppColors.muted);

class TermsConditionsPage extends StatelessWidget {
  const TermsConditionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final titleStyle = _legalTitleStyle(context);
    final detailStyle = _legalDetailStyle(context);
    return RakPage(
      title: 'Terms & conditions',
      subtitle: 'RAK Interiors · Published project terms',
      onBack: () => context.pop(),
      child: ListView(
        padding: context.figPagePadding,
        children: [
          const RakStatusBanner(
            text: 'Interior projects · Read the full terms below.',
          ),
          const SizedBox(height: AppSpacing.sm),
          RakInfoCard(
            title: 'Quotation & scope',
            detail:
                'Published quotations are valid for 30 days. Work outside the estimate is excluded.',
            titleStyle: titleStyle,
            detailStyle: detailStyle,
          ),
          const SizedBox(height: AppSpacing.sm),
          RakInfoCard(
            title: 'Payments & booking',
            detail:
                'Payment stages depend on the project category. Review the booking and payment conditions before proceeding.',
            titleStyle: titleStyle,
            detailStyle: detailStyle,
          ),
          const SizedBox(height: AppSpacing.sm),
          RakInfoCard(
            title: 'Warranty & service',
            detail:
                'Coverage varies by product and brand. The published terms explain exclusions and service conditions.',
            titleStyle: titleStyle,
            detailStyle: detailStyle,
          ),
          const SizedBox(height: AppSpacing.sm),
          RakButton(
            label: 'Read full published terms',
            onPressed: () {
              final loc = GoRouterState.of(context).matchedLocation;
              context.push(
                loc.startsWith('/terms')
                    ? '/terms/published'
                    : '/account/terms/published',
              );
            },
          ),
        ],
      ),
    );
  }
}

class PublishedTermsPage extends StatelessWidget {
  const PublishedTermsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final titleStyle = _legalTitleStyle(context);
    final detailStyle = _legalDetailStyle(context);
    return RakPage(
      title: 'Published terms',
      subtitle: 'RAK Interiors · Full project agreement terms',
      onBack: () => context.pop(),
      child: ListView(
        padding: context.figPagePadding,
        children: [
          const RakStatusBanner(
            text: 'Effective for all residential & commercial interior contracts.',
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Project Execution & Timeline', style: textTheme.titleSmall),
          const SizedBox(height: AppSpacing.xs),
          RakInfoCard(
            title: '1. Design sign-off & revisions',
            detail:
                'Production begins only after written 2D/3D design and material finish approval. Changes requested after factory release may affect cost and handover dates.',
            titleStyle: titleStyle,
            detailStyle: detailStyle,
          ),
          const SizedBox(height: AppSpacing.sm),
          RakInfoCard(
            title: '2. Site readiness & access',
            detail:
                'Civil, electrical, and plumbing prerequisites must be completed before modular installation. Delays in site readiness shift the target handover schedule.',
            titleStyle: titleStyle,
            detailStyle: detailStyle,
          ),
          const SizedBox(height: AppSpacing.sm),
          RakInfoCard(
            title: '3. Variations & additional scope',
            detail:
                'Any additions or modifications beyond the approved quotation are billed via a separate variation order upon customer confirmation.',
            titleStyle: titleStyle,
            detailStyle: detailStyle,
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Cancellations & Warranty', style: textTheme.titleSmall),
          const SizedBox(height: AppSpacing.xs),
          RakInfoCard(
            title: '4. Booking & cancellation',
            detail:
                'Booking advances cover initial site measurement and design engineering. Custom-manufactured items cannot be cancelled once production starts.',
            titleStyle: titleStyle,
            detailStyle: detailStyle,
          ),
          const SizedBox(height: AppSpacing.sm),
          RakInfoCard(
            title: '5. Warranty exclusions',
            detail:
                'The 10-year structural warranty covers manufacturing defects under normal residential use and excludes waterlogging, misuse, or third-party alterations.',
            titleStyle: titleStyle,
            detailStyle: detailStyle,
          ),
          const SizedBox(height: AppSpacing.md),
          RakButton(
            label: 'Back to terms',
            style: RakButtonStyle.secondary,
            onPressed: () => context.pop(),
          ),
        ],
      ),
    );
  }
}

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final titleStyle = _legalTitleStyle(context);
    final detailStyle = _legalDetailStyle(context);
    return RakPage(
      title: 'Privacy policy',
      subtitle: 'RAK Interiors · Data & account privacy',
      onBack: () => context.pop(),
      child: ListView(
        padding: context.figPagePadding,
        children: [
          const RakStatusBanner(
            text: 'Your personal details and project files are kept private.',
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Data Collection & Use', style: textTheme.titleSmall),
          const SizedBox(height: AppSpacing.xs),
          RakInfoCard(
            title: 'Information we collect',
            detail:
                'We collect your mobile number, name, and delivery address to authenticate your account, track your interior projects, and fulfil shop orders.',
            titleStyle: titleStyle,
            detailStyle: detailStyle,
          ),
          const SizedBox(height: AppSpacing.sm),
          RakInfoCard(
            title: 'Project documents & media',
            detail:
                'Site photos, quotations, approved designs, and payment ledgers are restricted to your verified account via short-lived signed links.',
            titleStyle: titleStyle,
            detailStyle: detailStyle,
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Security & Your Rights', style: textTheme.titleSmall),
          const SizedBox(height: AppSpacing.xs),
          RakInfoCard(
            title: 'Device & push notifications',
            detail:
                'Push tokens are registered only with your permission to notify you about site updates and order status, and are removed on sign-out.',
            titleStyle: titleStyle,
            detailStyle: detailStyle,
          ),
          const SizedBox(height: AppSpacing.sm),
          RakInfoCard(
            title: 'Account deletion',
            detail:
                'You can request permanent account deletion at any time from your account settings after OTP verification.',
            titleStyle: titleStyle,
            detailStyle: detailStyle,
          ),
        ],
      ),
    );
  }
}
