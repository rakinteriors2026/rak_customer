import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rak_customer/core/navigation/auth_return.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_text.dart';
import 'package:rak_customer/features/auth/presentation/cubit/session_cubit.dart';
import 'package:rak_customer/features/auth/presentation/widgets/account_link_rows.dart';
import 'package:rak_customer/shared/widgets/fig_text.dart';
import 'package:rak_customer/shared/widgets/rak_button.dart';
import 'package:rak_customer/shared/widgets/rak_page.dart';

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  @override
  void initState() {
    super.initState();
    context.read<SessionCubit>().refreshProfile();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SessionCubit, SessionState>(
      builder: (context, state) {
        if (state is! SessionAuthenticated) {
          return _GuestAccountView();
        }
        final account = state.account;
        return RakPage(
          title: 'Your account',
          subtitle: account.displayName,
          child: ListView(
            padding: context.figPagePadding,
            children: [
              InkWell(
                onTap: () => context.push('/account/details'),
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: context.s(8)),
                  child: Row(
                    children: [
                      Icon(
                        CupertinoIcons.phone,
                        size: context.s(18),
                        color: AppColors.muted,
                      ),
                      SizedBox(width: context.s(14)),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            FigText(
                              account.phone,
                              style: AppText.title.copyWith(fontSize: 15),
                            ),
                            SizedBox(height: context.s(2)),
                            FigText(
                              'Verified mobile · View account details',
                              style: AppText.caption.copyWith(fontSize: 11.5),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        CupertinoIcons.chevron_right,
                        size: context.s(14),
                        color: AppColors.muted,
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: context.s(8)),
              AccountLinkSection(
                items: [
                  AccountLinkItem(
                    icon: CupertinoIcons.heart,
                    title: 'Favourites',
                    detail: 'Pieces you saved',
                    onTap: () => context.push('/favourites'),
                  ),
                  AccountLinkItem(
                    icon: CupertinoIcons.doc_text,
                    title: 'Quote enquiries',
                    detail: 'Requests that are not orders',
                    onTap: () => context.push('/enquiries'),
                  ),
                  AccountLinkItem(
                    icon: CupertinoIcons.bag,
                    title: 'Your cart',
                    detail: 'Items ready for checkout',
                    onTap: () => context.push('/cart'),
                  ),
                  AccountLinkItem(
                    icon: CupertinoIcons.cube_box,
                    title: 'Your orders',
                    detail: 'Track furniture and decor orders',
                    onTap: () => context.push('/orders'),
                  ),
                  AccountLinkItem(
                    icon: CupertinoIcons.location,
                    title: 'Saved addresses',
                    detail: 'Delivery details',
                    onTap: () => context.push('/address'),
                  ),
                  AccountLinkItem(
                    icon: CupertinoIcons.bell,
                    title: 'Notifications',
                    detail: account.hasProjects
                        ? 'Project updates and order activity'
                        : 'Order and account updates',
                    onTap: () => context.push('/notifications'),
                  ),
                ],
              ),
              SizedBox(height: context.s(20)),
              if (account.hasProjects) ...[
                AccountLinkSection(
                  heading: 'Your project',
                  items: [
                    AccountLinkItem(
                      icon: CupertinoIcons.square_list,
                      title: 'Project home',
                      detail: 'Progress, reviews and site photos',
                      onTap: () => context.push('/projects/overview'),
                    ),
                    AccountLinkItem(
                      icon: CupertinoIcons.house,
                      title: 'Projects',
                      detail: 'Your interior workspace',
                      onTap: () => context.go('/projects'),
                    ),
                    AccountLinkItem(
                      icon: CupertinoIcons.chat_bubble,
                      title: 'Project support',
                      detail: 'Questions for your consultant',
                      onTap: () => context.push('/support'),
                    ),
                  ],
                ),
                SizedBox(height: context.s(20)),
              ],
              AccountLinkSection(
                heading: 'Studio',
                items: [
                  AccountLinkItem(
                    icon: CupertinoIcons.chat_bubble,
                    title: 'Contact customer support',
                    detail: 'Talk to your consultant',
                    onTap: () => context.push('/account/customer-support'),
                  ),
                  AccountLinkItem(
                    icon: CupertinoIcons.info,
                    title: 'About RAK Interiors',
                    detail: 'The studio',
                    onTap: () => context.push('/account/about'),
                  ),
                  AccountLinkItem(
                    icon: CupertinoIcons.doc_plaintext,
                    title: 'Terms & conditions',
                    detail: 'How we work with you',
                    onTap: () => context.push('/account/terms'),
                  ),
                ],
              ),
              SizedBox(height: context.s(8)),
              AccountTextAction(
                icon: CupertinoIcons.square_arrow_right,
                label: 'Sign out',
                onTap: () async {
                  await context.read<SessionCubit>().signOut();
                  if (context.mounted) context.go('/login');
                },
              ),
              AccountTextAction(
                icon: CupertinoIcons.trash,
                label: 'Delete account',
                color: AppColors.error,
                onTap: () => context.push('/account/delete'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _GuestAccountView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return RakPage(
      title: 'Your account',
      subtitle: 'Sign in for projects, orders and saved addresses.',
      child: ListView(
        padding: context.figPagePadding,
        children: [
          const FigText(
            'Projects, orders and saved addresses live here once you are signed in.',
            style: AppText.body,
            color: AppColors.muted,
          ),
          SizedBox(height: context.s(24)),
          AccountLinkSection(
            heading: 'Your project',
            items: [
              AccountLinkItem(
                icon: CupertinoIcons.house,
                title: 'Projects',
                detail: 'Interior work linked to your account',
                onTap: () => context.go('/projects'),
              ),
              AccountLinkItem(
                icon: CupertinoIcons.cube_box,
                title: 'Orders',
                detail: 'Track furniture deliveries',
                onTap: () => context.push('/orders'),
              ),
              AccountLinkItem(
                icon: CupertinoIcons.chat_bubble,
                title: 'Project support',
                detail: 'Questions for your consultant',
                onTap: () => context.push('/support'),
              ),
            ],
          ),
          SizedBox(height: context.s(20)),
          RakButton(
            label: 'Sign in',
            onPressed: () =>
                context.push(AuthReturn.loginLocation(from: '/account')),
          ),
          SizedBox(height: context.s(28)),
          AccountLinkSection(
            items: [
              AccountLinkItem(
                icon: CupertinoIcons.bag,
                title: 'Explore the shop',
                detail: 'Furniture and finishes',
                onTap: () => context.go('/shop'),
              ),
              AccountLinkItem(
                icon: CupertinoIcons.info,
                title: 'About RAK Interiors',
                detail: 'The studio',
                onTap: () => context.push('/account/about'),
              ),
              AccountLinkItem(
                icon: CupertinoIcons.doc_text,
                title: 'Terms & conditions',
                detail: 'How we work with you',
                onTap: () => context.push('/account/terms'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
