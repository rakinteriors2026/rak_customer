import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_text.dart';
import 'package:rak_customer/shared/widgets/rak_page.dart';

class ProjectSectionPage extends StatelessWidget {
  const ProjectSectionPage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.returnTo,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final String? returnTo;

  @override
  Widget build(BuildContext context) {
    return RakPage(
      title: title,
      subtitle: subtitle,
      titleStyle: AppText.title.copyWith(
        fontSize: 16.5,
        fontWeight: FontWeight.w700,
      ),
      onBack: () {
        final destination = returnTo;
        if (destination != null) {
          context.go(destination);
          return;
        }
        if (context.canPop()) {
          context.pop();
          return;
        }
        context.go('/account');
      },
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: context.figPagePadding,
            sliver: SliverFillRemaining(
              hasScrollBody: false,
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}
