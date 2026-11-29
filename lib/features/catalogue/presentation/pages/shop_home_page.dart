import 'package:flutter/material.dart';
import 'package:rak_customer/core/domain/entities/account.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/features/catalogue/presentation/widgets/home_hero_section.dart';
import 'package:rak_customer/features/catalogue/presentation/widgets/home_project_and_cta.dart';
import 'package:rak_customer/features/catalogue/presentation/widgets/home_rails_section.dart';
import 'package:rak_customer/shared/widgets/rak_page.dart';

/// Minimal, high-end editorial storefront & interior progress home.
class ShopHomePage extends StatelessWidget {
  const ShopHomePage({super.key, required this.interiorAccounts});

  final Stream<Account?> interiorAccounts;

  @override
  Widget build(BuildContext context) {
    return RakPage(
      header: const HomeHeader(),
      contentGap: 4,
      child: ListView(
        padding: context.figPagePadding,
        children: [
          const EditorialHomeHero(),
          SizedBox(height: context.s(14)),
          const TrustGuaranteeBar(),
          SizedBox(height: context.s(14)),
          const QuickExplorePills(),
          SizedBox(height: context.s(16)),
          const DesignOfferBanner(),
          SizedBox(height: context.s(20)),
          InteriorWorkSection(accounts: interiorAccounts),
          const FeaturedWorkSection(),
          const FeaturedProductsSection(),
          const HomeServicesSection(),
          const ConsultationCard(),
          SizedBox(height: context.s(20)),
        ],
      ),
    );
  }
}
