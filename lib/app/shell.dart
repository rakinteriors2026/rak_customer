import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_layout.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_text.dart';
import 'package:rak_customer/features/auth/presentation/cubit/session_cubit.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _selectTab(BuildContext context, int index, String path) {
    context.go(path);
    navigationShell.route.branches[index].navigatorKey.currentState?.popUntil(
      (route) => route.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    final sessionState = context.watch<SessionCubit>().state;
    final hasProjects =
        sessionState is SessionAuthenticated && sessionState.account.hasProjects;
    final path = GoRouterState.of(context).uri.path;
    const rootTabs = {'/home', '/showcase', '/projects', '/shop', '/account'};
    final hideNav = !rootTabs.contains(path) || context.canPop();
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: navigationShell,
      bottomNavigationBar: hideNav
          ? null
          : DecoratedBox(
              decoration: const BoxDecoration(
                color: AppColors.surface,
              ),
              child: SafeArea(
                top: false,
                minimum: EdgeInsets.only(bottom: context.s(6)),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    context.s(8),
                    0,
                    context.s(8),
                    context.s(6),
                  ),
                  child: Row(
                    children: [
                      _Tab(
                        label: 'Home',
                        icon: CupertinoIcons.house,
                        selectedIcon: CupertinoIcons.house_fill,
                        selected: navigationShell.currentIndex == 0,
                        onTap: () => _selectTab(context, 0, '/home'),
                      ),
                      _Tab(
                        label: 'Inspiration',
                        icon: CupertinoIcons.photo,
                        selectedIcon: CupertinoIcons.photo_fill,
                        selected: navigationShell.currentIndex == 1,
                        onTap: () => _selectTab(context, 1, '/showcase'),
                      ),
                      if (hasProjects)
                        _Tab(
                          label: 'Projects',
                          icon: CupertinoIcons.square_grid_2x2,
                          selectedIcon: CupertinoIcons.square_grid_2x2_fill,
                          selected: navigationShell.currentIndex == 2,
                          onTap: () => _selectTab(context, 2, '/projects'),
                        ),
                      _Tab(
                        label: 'Shop',
                        icon: CupertinoIcons.bag,
                        selectedIcon: CupertinoIcons.bag_fill,
                        selected: navigationShell.currentIndex == 3,
                        onTap: () => _selectTab(context, 3, '/shop'),
                      ),
                      _Tab(
                        label: 'Account',
                        icon: CupertinoIcons.person,
                        selectedIcon: CupertinoIcons.person_fill,
                        selected: navigationShell.currentIndex == 4,
                        onTap: () => _selectTab(context, 4, '/account'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.ink : AppColors.subtle;
    final iconSize = context.s(AppLayout.navIcon);
    return Expanded(
      child: InkWell(
        onTap: onTap,
        splashColor: AppColors.brass.withValues(alpha: 0.10),
        highlightColor: AppColors.brass.withValues(alpha: 0.05),
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            if (selected)
              Positioned(
                top: 0,
                child: Container(
                  width: context.s(28),
                  height: context.s(2.5),
                  decoration: BoxDecoration(
                    color: AppColors.brass,
                    borderRadius: BorderRadius.circular(context.s(2)),
                  ),
                ),
              ),
            Padding(
              padding: EdgeInsets.only(top: context.s(10)),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    selected ? selectedIcon : icon,
                    color: color,
                    size: iconSize,
                  ),
                  SizedBox(height: context.s(AppLayout.navGap)),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption2.copyWith(
                      color: color,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
