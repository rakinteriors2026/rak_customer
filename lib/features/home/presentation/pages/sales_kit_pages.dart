import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_text.dart';
import 'package:rak_customer/shared/widgets/fig_text.dart';
import 'package:rak_customer/shared/widgets/rak_button.dart';
import 'package:rak_customer/shared/widgets/rak_page.dart';
import 'package:rak_customer/shared/widgets/rak_photo.dart';

void _openSupport(BuildContext context, {required String subject, required String message}) {
  context.push(Uri(path: '/support', queryParameters: {'subject': subject, 'message': message}).toString());
}

final _titleStyle = AppText.title.copyWith(fontSize: 15.5, fontWeight: FontWeight.w700, color: AppColors.ink);
final _sectionStyle = AppText.label.copyWith(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.ink);
final _bodyStyle = AppText.caption.copyWith(fontSize: 12, color: AppColors.muted, height: 1.45);
final _metaStyle = AppText.caption2.copyWith(fontSize: 11, color: AppColors.muted);

class SalesKitPage extends StatelessWidget {
  const SalesKitPage({super.key});

  @override
  Widget build(BuildContext context) => RakPage(
    title: 'Materials & Finishes',
    subtitle: 'Catalogue & samples',
    titleStyle: AppText.title.copyWith(fontSize: 16.5, fontWeight: FontWeight.w700),
    onBack: () => context.pop(),
    child: ListView(
      padding: context.figPagePadding,
      children: [
        Material(
          color: AppColors.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(context.s(16)),
            side: const BorderSide(color: AppColors.line),
          ),
          child: InkWell(
            onTap: () => context.push('/sales-kit/story'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    const RakPhoto(
                      asset:
                          'https://images.unsplash.com/photo-1600210492486-724fe5c67fb0?auto=format&fit=crop&w=900&q=80',
                      height: 210,
                      radius: 0,
                    ),
                    const Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [
                              Color(0x991C1917),
                              Color(0x001C1917),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: context.s(14),
                      top: context.s(14),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: context.s(10),
                          vertical: context.s(4),
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.brass,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'FEATURED CONCEPT',
                          style: AppText.caption2.copyWith(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.7,
                            color: AppColors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: EdgeInsets.all(context.s(16)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: FigText(
                              'The Courtyard Home',
                              style: _titleStyle,
                            ),
                          ),
                          Container(
                            width: context.s(26),
                            height: context.s(26),
                            decoration: const BoxDecoration(
                              color: AppColors.soft,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              CupertinoIcons.arrow_right,
                              size: context.s(12),
                              color: AppColors.ink,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: context.s(4)),
                      FigText(
                        'Warm contemporary · living, kitchen and bedrooms',
                        style: _bodyStyle,
                      ),
                      SizedBox(height: context.s(12)),
                      Wrap(
                        spacing: context.s(8),
                        runSpacing: context.s(6),
                        children: [
                          _FinishPill(label: 'Warm Oak'),
                          _FinishPill(label: 'Matte Finish'),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: context.s(24)),
        FigText(
          'In this project',
          style: _sectionStyle,
          color: AppColors.ink,
        ),
        SizedBox(height: context.s(10)),
        const _MaterialLinkCard(subtitle: 'Finish, care and how it is specified'),
      ],
    ),
  );
}

class ProjectStoryPage extends StatelessWidget {
  const ProjectStoryPage({super.key});

  @override
  Widget build(BuildContext context) => RakPage(
    title: 'The Courtyard Home',
    subtitle: 'Design concept · Project story',
    titleStyle: AppText.title.copyWith(fontSize: 16.5, fontWeight: FontWeight.w700),
    onBack: () => context.pop(),
    bottomBar: _FixedAction(
      child: RakButton(
        label: 'Discuss a similar project',
        onPressed: () => _openSupport(context, subject: 'The Courtyard Home', message: 'I would like to discuss adapting this Courtyard Home style to my space.'),
      ),
    ),
    child: ListView(
      padding: context.figPagePadding,
      children: [
        const RakPhoto(
          asset:
              'https://images.unsplash.com/photo-1600210492486-724fe5c67fb0?auto=format&fit=crop&w=900&q=80',
          height: 200,
        ),
        SizedBox(height: context.s(16)),
        FigText('A warmer way to come home.', style: _titleStyle),
        SizedBox(height: context.s(4)),
        FigText('Natural tones, generous storage and space to breathe.', style: _bodyStyle),
        SizedBox(height: context.s(16)),
        const _SpecCard(specs: [('Scope', 'Living, kitchen and bedrooms'), ('Style', 'Warm contemporary')]),
        SizedBox(height: context.s(18)),
        FigText('Approach', style: _sectionStyle),
        SizedBox(height: context.s(4)),
        FigText('Storage follows the walls, leaving the centre open. Oak tones connect the living area with the kitchen.', style: _bodyStyle),
        SizedBox(height: context.s(18)),
        const _MaterialLinkCard(subtitle: 'The finish used through this home'),
      ],
    ),
  );
}

class MaterialDetailsPage extends StatelessWidget {
  const MaterialDetailsPage({super.key});

  @override
  Widget build(BuildContext context) => RakPage(
    title: 'Oak-look laminate',
    subtitle: 'Material guide',
    titleStyle: AppText.title.copyWith(fontSize: 16.5, fontWeight: FontWeight.w700),
    onBack: () => context.pop(),
    bottomBar: _FixedAction(
      child: RakButton(
        label: 'Ask about this material',
        onPressed: () => _openSupport(context, subject: 'Oak-look laminate', message: 'I would like to confirm the oak-look laminate shade and matching datasheet.'),
      ),
    ),
    child: ListView(
      padding: context.figPagePadding,
      children: [
        const RakPhoto(
          asset:
              'https://images.unsplash.com/photo-1616486338812-3dadae4b4ace?auto=format&fit=crop&w=900&q=80',
          height: 190,
        ),
        SizedBox(height: context.s(16)),
        FigText('A warm finish for everyday spaces.', style: _titleStyle),
        SizedBox(height: context.s(4)),
        FigText('An oak-inspired grain. Confirm the final shade with a physical sample.', style: _bodyStyle),
        SizedBox(height: context.s(16)),
        const _SpecCard(specs: [
          ('Used for', 'Cabinetry and wall panels'),
          ('Appearance', 'Woodgrain, matte'),
          ('Selection', 'Brand and grade are confirmed in the quote'),
        ]),
        SizedBox(height: context.s(18)),
        FigText('Care', style: _sectionStyle),
        SizedBox(height: context.s(4)),
        FigText('Use a soft, lightly damp cloth. Avoid abrasive cleaners and standing water. Follow the selected manufacturer’s care guide.', style: _bodyStyle),
        SizedBox(height: context.s(12)),
        FigText('Thickness, certification and warranty depend on the product chosen. Ask your consultant for the datasheet.', style: _metaStyle),
      ],
    ),
  );
}

class _MaterialLinkCard extends StatelessWidget {
  const _MaterialLinkCard({required this.subtitle});
  final String subtitle;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surface,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(context.s(14)), side: const BorderSide(color: AppColors.line)),
    child: InkWell(
      onTap: () => context.push('/sales-kit/materials'),
      borderRadius: BorderRadius.circular(context.s(14)),
      child: Padding(
        padding: EdgeInsets.all(context.s(12)),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(context.s(10)),
              child: Image.network(
                'https://images.unsplash.com/photo-1616486338812-3dadae4b4ace?auto=format&fit=crop&w=300&q=80',
                width: context.s(54),
                height: context.s(54),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Image.asset(
                  'assets/photos/oak_laminate.png',
                  width: context.s(54),
                  height: context.s(54),
                  fit: BoxFit.cover,
                ),
              ),
            ),
            SizedBox(width: context.s(12)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FigText('Oak-look laminate', style: AppText.caption.copyWith(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.ink)),
                  SizedBox(height: context.s(2)),
                  FigText(subtitle, style: _metaStyle),
                ],
              ),
            ),
            Icon(CupertinoIcons.chevron_right, size: context.s(14), color: AppColors.subtle),
          ],
        ),
      ),
    ),
  );
}

class _SpecCard extends StatelessWidget {
  const _SpecCard({required this.specs});
  final List<(String, String)> specs;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(context.s(14)), border: Border.all(color: AppColors.line)),
    child: Column(
      children: [
        for (var i = 0; i < specs.length; i++) ...[
          if (i > 0) const Divider(height: 1, color: AppColors.line),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: context.s(14), vertical: context.s(12)),
            child: Row(
              children: [
                Expanded(flex: 2, child: FigText(specs[i].$1, style: _metaStyle)),
                Expanded(flex: 3, child: FigText(specs[i].$2, textAlign: TextAlign.right, style: AppText.caption.copyWith(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.ink))),
              ],
            ),
          ),
        ],
      ],
    ),
  );
}

class _FinishPill extends StatelessWidget {
  const _FinishPill({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(
      horizontal: context.s(10),
      vertical: context.s(4),
    ),
    decoration: BoxDecoration(
      color: AppColors.soft,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      style: AppText.caption2.copyWith(
        fontSize: 10.5,
        fontWeight: FontWeight.w600,
        color: AppColors.brass,
      ),
    ),
  );
}

class _FixedAction extends StatelessWidget {
  const _FixedAction({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(color: AppColors.surface, border: Border(top: BorderSide(color: AppColors.line))),
    child: SafeArea(
      top: false,
      child: Padding(padding: EdgeInsets.fromLTRB(context.s(24), context.s(12), context.s(24), context.s(8)), child: child),
    ),
  );
}
