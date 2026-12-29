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
        if (state is! SessionAuthenticated) return const _GuestAccountView();
        final account = state.account;
        final initial = account.displayName.trim().isNotEmpty ? account.displayName.trim()[0].toUpperCase() : 'R';
        return RakPage(
          title: 'Your account',
          subtitle: account.displayName,
          titleStyle: AppText.title.copyWith(fontSize: 17, fontWeight: FontWeight.w700),
          child: ListView(
            padding: context.figPagePadding,
            children: [
              Material(
                color: AppColors.surface,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(context.s(16)), side: const BorderSide(color: AppColors.line)),
                child: InkWell(
                  onTap: () => context.push('/account/details'),
                  borderRadius: BorderRadius.circular(context.s(16)),
                  child: Padding(
                    padding: EdgeInsets.all(context.s(14)),
                    child: Row(
                      children: [
                        Container(
                          width: context.s(44),
                          height: context.s(44),
                          decoration: const BoxDecoration(color: AppColors.soft, shape: BoxShape.circle),
                          alignment: Alignment.center,
                          child: Text(initial, style: AppText.title.copyWith(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.brass)),
                        ),
                        SizedBox(width: context.s(12)),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(child: FigText(account.phone, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.caption.copyWith(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.ink), color: AppColors.ink)),
                                  SizedBox(width: context.s(8)),
                                  Container(
                                    padding: EdgeInsets.symmetric(horizontal: context.s(7), vertical: context.s(2)),
                                    decoration: BoxDecoration(color: AppColors.successBg, borderRadius: BorderRadius.circular(999), border: Border.all(color: AppColors.successBorder)),
                                    child: Text('Verified', style: AppText.caption2.copyWith(fontSize: 9.5, fontWeight: FontWeight.w600, color: AppColors.success)),
                                  ),
                                ],
                              ),
                              SizedBox(height: context.s(2)),
                              FigText('View account details', style: AppText.caption2.copyWith(fontSize: 10.5), color: AppColors.muted),
                            ],
                          ),
                        ),
                        Icon(CupertinoIcons.chevron_right, size: context.s(14), color: AppColors.subtle),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(height: context.s(18)),
              AccountLinkSection(
                heading: 'Shopping & activity',
                items: [
                  AccountLinkItem(icon: CupertinoIcons.heart, title: 'Favourites', detail: 'Pieces you saved', onTap: () => context.push('/favourites')),
                  AccountLinkItem(icon: CupertinoIcons.doc_text, title: 'Quote enquiries', detail: 'Requests that are not orders', onTap: () => context.push('/enquiries')),
                  AccountLinkItem(icon: CupertinoIcons.bag, title: 'Your cart', detail: 'Items ready for checkout', onTap: () => context.push('/cart')),
                  AccountLinkItem(icon: CupertinoIcons.cube_box, title: 'Your orders', detail: 'Track furniture and decor orders', onTap: () => context.push('/orders')),
                  AccountLinkItem(icon: CupertinoIcons.location, title: 'Saved addresses', detail: 'Delivery details', onTap: () => context.push('/address')),
                  AccountLinkItem(icon: CupertinoIcons.bell, title: 'Notifications', detail: account.hasProjects ? 'Project updates and order activity' : 'Order and account updates', onTap: () => context.push('/notifications')),
                ],
              ),
              SizedBox(height: context.s(20)),
              if (account.hasProjects) ...[
                AccountLinkSection(
                  heading: 'Your project',
                  items: [
                    AccountLinkItem(icon: CupertinoIcons.square_list, title: 'Project home', detail: 'Progress, reviews and site photos', onTap: () => context.push('/projects/overview')),
                    AccountLinkItem(icon: CupertinoIcons.house, title: 'Projects', detail: 'Your interior workspace', onTap: () => context.go('/projects')),
                    AccountLinkItem(icon: CupertinoIcons.chat_bubble, title: 'Project support', detail: 'Questions for your consultant', onTap: () => context.push('/support')),
                  ],
                ),
                SizedBox(height: context.s(20)),
              ],
              AccountLinkSection(
                heading: 'Studio',
                items: [
                  AccountLinkItem(icon: CupertinoIcons.chat_bubble, title: 'Contact customer support', detail: 'Talk to your consultant', onTap: () => context.push('/account/customer-support')),
                  AccountLinkItem(icon: CupertinoIcons.info, title: 'About RAK Interiors', detail: 'The studio', onTap: () => context.push('/account/about')),
                  AccountLinkItem(icon: CupertinoIcons.doc_plaintext, title: 'Terms & conditions', detail: 'How we work with you', onTap: () => context.push('/account/terms')),
                ],
              ),
              SizedBox(height: context.s(20)),
              Material(
                color: AppColors.surface,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(context.s(16)), side: const BorderSide(color: AppColors.line)),
                child: Column(
                  children: [
                    AccountTextAction(
                      icon: CupertinoIcons.square_arrow_right,
                      label: 'Sign out',
                      onTap: () async {
                        await context.read<SessionCubit>().signOut();
                        if (context.mounted) context.go('/login');
                      },
                    ),
                    const Divider(height: 1, color: AppColors.line),
                    AccountTextAction(
                      icon: CupertinoIcons.trash,
                      label: 'Delete account',
                      color: AppColors.error,
                      onTap: () => context.push('/account/delete'),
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

class _GuestAccountView extends StatelessWidget {
  const _GuestAccountView();
  @override
  Widget build(BuildContext context) {
    return RakPage(
      title: 'Your account',
      subtitle: 'Sign in for projects, orders and saved addresses.',
      titleStyle: AppText.title.copyWith(fontSize: 17, fontWeight: FontWeight.w700),
      child: ListView(
        padding: context.figPagePadding,
        children: [
          Container(
            padding: EdgeInsets.all(context.s(16)),
            decoration: BoxDecoration(color: AppColors.soft, borderRadius: BorderRadius.circular(context.s(16)), border: Border.all(color: AppColors.line)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FigText('Welcome to RAK', style: AppText.label.copyWith(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.ink), color: AppColors.ink),
                SizedBox(height: context.s(4)),
                FigText('Projects, orders and saved addresses live here once you are signed in.', style: AppText.caption2.copyWith(fontSize: 11.5), color: AppColors.muted),
                SizedBox(height: context.s(14)),
                RakButton(label: 'Sign in', onPressed: () => context.push(AuthReturn.loginLocation(from: '/account'))),
              ],
            ),
          ),
          SizedBox(height: context.s(20)),
          AccountLinkSection(
            heading: 'Your project',
            items: [
              AccountLinkItem(icon: CupertinoIcons.house, title: 'Projects', detail: 'Interior work linked to your account', onTap: () => context.go('/projects')),
              AccountLinkItem(icon: CupertinoIcons.cube_box, title: 'Orders', detail: 'Track furniture deliveries', onTap: () => context.push('/orders')),
              AccountLinkItem(icon: CupertinoIcons.chat_bubble, title: 'Project support', detail: 'Questions for your consultant', onTap: () => context.push('/support')),
            ],
          ),
          SizedBox(height: context.s(20)),
          AccountLinkSection(
            heading: 'Explore',
            items: [
              AccountLinkItem(icon: CupertinoIcons.bag, title: 'Explore the shop', detail: 'Furniture and finishes', onTap: () => context.go('/shop')),
              AccountLinkItem(icon: CupertinoIcons.info, title: 'About RAK Interiors', detail: 'The studio', onTap: () => context.push('/account/about')),
              AccountLinkItem(icon: CupertinoIcons.doc_text, title: 'Terms & conditions', detail: 'How we work with you', onTap: () => context.push('/account/terms')),
            ],
          ),
        ],
      ),
    );
  }
}
