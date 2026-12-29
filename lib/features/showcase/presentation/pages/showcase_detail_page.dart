import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rak_customer/core/di/injection.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_text.dart';
import 'package:rak_customer/features/showcase/domain/entities/showcase_project.dart';
import 'package:rak_customer/features/showcase/presentation/cubit/showcase_detail_cubit.dart';
import 'package:rak_customer/shared/widgets/app_error_state.dart';
import 'package:rak_customer/shared/widgets/app_loading.dart';
import 'package:rak_customer/shared/widgets/fig_text.dart';
import 'package:rak_customer/shared/widgets/rak_button.dart';
import 'package:rak_customer/shared/widgets/rak_page.dart';

const _fallbackRoom =
    'https://images.unsplash.com/photo-1600210492486-724fe5c67fb0?auto=format&fit=crop&w=900&q=80';
const _fallbackPiece =
    'https://images.unsplash.com/photo-1616486338812-3dadae4b4ace?auto=format&fit=crop&w=500&q=80';

Widget _smartImg(BuildContext context, String src, double height, String fallbackUrl, {double radius = 16, double? width}) {
  final fallback = Image.network(
    fallbackUrl,
    width: width ?? double.infinity,
    height: context.s(height),
    fit: BoxFit.cover,
    errorBuilder: (_, _, _) => ColoredBox(color: AppColors.soft, child: SizedBox(width: width ?? double.infinity, height: context.s(height))),
  );
  final path = src.trim();
  final img = path.startsWith('http')
      ? Image.network(path, width: width ?? double.infinity, height: context.s(height), fit: BoxFit.cover, errorBuilder: (_, _, _) => fallback)
      : Image.asset(path, width: width ?? double.infinity, height: context.s(height), fit: BoxFit.cover, errorBuilder: (_, _, _) => fallback);
  return radius <= 0 ? img : ClipRRect(borderRadius: BorderRadius.circular(context.s(radius)), child: img);
}

class ShowcaseDetailPage extends StatelessWidget {
  const ShowcaseDetailPage({super.key, required this.projectId});
  final String projectId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<ShowcaseDetailCubit>()..load(projectId),
      child: _ShowcaseDetailView(projectId: projectId),
    );
  }
}

class _ShowcaseDetailView extends StatelessWidget {
  const _ShowcaseDetailView({required this.projectId});
  final String projectId;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ShowcaseDetailCubit, ShowcaseDetailState>(
      builder: (context, state) => switch (state) {
        ShowcaseDetailLoading() => RakPage(
          title: 'Finished work',
          subtitle: 'A RAK interior',
          titleStyle: AppText.title.copyWith(fontSize: 16.5, fontWeight: FontWeight.w700),
          onBack: () => context.pop(),
          child: const AppLoading(),
        ),
        ShowcaseDetailError(:final message) => RakPage(
          title: 'Finished work',
          subtitle: 'A RAK interior',
          titleStyle: AppText.title.copyWith(fontSize: 16.5, fontWeight: FontWeight.w700),
          onBack: () => context.pop(),
          child: AppErrorState(message: message, onRetry: () => context.read<ShowcaseDetailCubit>().load(projectId)),
        ),
        ShowcaseDetailLoaded(:final project) => RakPage(
          title: project.title,
          subtitle: '${project.styleLabel} · ${project.homeType}',
          titleStyle: AppText.title.copyWith(fontSize: 16.5, fontWeight: FontWeight.w700),
          onBack: () => context.pop(),
          bottomBar: _DiscussBar(project: project),
          child: _ShowcaseBody(project: project),
        ),
      },
    );
  }
}

class _ShowcaseBody extends StatelessWidget {
  const _ShowcaseBody({required this.project});
  final ShowcaseProject project;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: context.figPagePadding,
      children: [
        Stack(
          children: [
            _smartImg(context, project.coverAsset, 210, _fallbackRoom),
            Positioned(
              left: context.s(12),
              top: context.s(12),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: context.s(9), vertical: context.s(3.5)),
                decoration: BoxDecoration(color: AppColors.surface.withValues(alpha: 0.94), borderRadius: BorderRadius.circular(999)),
                child: Text(project.styleLabel.toUpperCase(), style: AppText.caption2.copyWith(fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 0.6, color: AppColors.brass)),
              ),
            ),
          ],
        ),
        SizedBox(height: context.s(16)),
        FigText(project.summary, style: AppText.title.copyWith(fontSize: 15.5, fontWeight: FontWeight.w700, color: AppColors.ink), color: AppColors.ink),
        SizedBox(height: context.s(5)),
        Row(
          children: [
            Icon(CupertinoIcons.location_solid, size: context.s(11), color: AppColors.brass),
            SizedBox(width: context.s(4)),
            Flexible(child: FigText('${project.styleLabel} · ${project.locationLabel}', style: AppText.caption2.copyWith(fontSize: 11.5), color: AppColors.muted)),
          ],
        ),
        SizedBox(height: context.s(16)),
        Container(
          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(context.s(14)), border: Border.all(color: AppColors.line)),
          child: Column(
            children: [
              _Spec(label: 'Home', value: project.homeType),
              const Divider(height: 1, color: AppColors.line),
              _Spec(label: 'Scope', value: project.scopeLabel),
            ],
          ),
        ),
        SizedBox(height: context.s(20)),
        FigText('Approach', style: AppText.label.copyWith(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.ink), color: AppColors.ink),
        SizedBox(height: context.s(6)),
        FigText(project.story, style: AppText.caption.copyWith(fontSize: 12.5, height: 1.5), color: AppColors.muted),
        if (project.gallery.length > 1) ...[
          SizedBox(height: context.s(22)),
          FigText('Rooms', style: AppText.label.copyWith(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.ink), color: AppColors.ink),
          SizedBox(height: context.s(10)),
          for (final image in project.gallery) ...[
            _smartImg(context, image.asset, 190, _fallbackRoom, radius: 14),
            if (image.caption != null) ...[
              SizedBox(height: context.s(6)),
              FigText(image.caption!, style: AppText.caption2.copyWith(fontSize: 11), color: AppColors.muted),
            ],
            SizedBox(height: context.s(14)),
          ],
        ],
        SizedBox(height: context.s(8)),
        FigText('Pieces in this home', style: AppText.label.copyWith(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.ink), color: AppColors.ink),
        SizedBox(height: context.s(3)),
        FigText('Tap a piece to see it in the shop.', style: AppText.caption2.copyWith(fontSize: 11), color: AppColors.muted),
        SizedBox(height: context.s(10)),
        Material(
          color: AppColors.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(context.s(16)), side: const BorderSide(color: AppColors.line)),
          child: Column(
            children: [
              for (var i = 0; i < project.pieces.length; i++) ...[
                if (i > 0) const Divider(height: 1, color: AppColors.line),
                _PieceRow(projectId: project.id, piece: project.pieces[i]),
              ],
            ],
          ),
        ),
        SizedBox(height: context.s(12)),
      ],
    );
  }
}

class _PieceRow extends StatelessWidget {
  const _PieceRow({required this.projectId, required this.piece});
  final String projectId;
  final ShowcasePiece piece;

  @override
  Widget build(BuildContext context) {
    final detail = piece.isInShop ? piece.categoryLabel : (piece.note ?? piece.categoryLabel);
    final row = Padding(
      padding: EdgeInsets.symmetric(horizontal: context.s(12), vertical: context.s(11)),
      child: Row(
        children: [
          _smartImg(context, piece.imageAsset, 52, _fallbackPiece, width: context.s(52), radius: 10),
          SizedBox(width: context.s(12)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FigText(piece.name, style: AppText.caption.copyWith(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.ink), color: AppColors.ink, maxLines: 1, overflow: TextOverflow.ellipsis),
                SizedBox(height: context.s(2)),
                FigText(detail, style: AppText.caption2.copyWith(fontSize: 10.5), color: AppColors.muted, maxLines: 2, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          if (piece.isInShop) ...[
            SizedBox(width: context.s(8)),
            Icon(CupertinoIcons.chevron_right, size: context.s(13), color: AppColors.subtle),
          ],
        ],
      ),
    );
    if (!piece.isInShop) return row;
    return InkWell(
      onTap: () => context.push('/showcase/$projectId/products/${piece.productId}'),
      child: row,
    );
  }
}

class _Spec extends StatelessWidget {
  const _Spec({required this.label, required this.value});
  final String label, value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(horizontal: context.s(14), vertical: context.s(12)),
    child: Row(
      children: [
        Expanded(flex: 2, child: FigText(label, style: AppText.caption2.copyWith(fontSize: 11), color: AppColors.muted)),
        Expanded(flex: 3, child: FigText(value, textAlign: TextAlign.right, style: AppText.caption.copyWith(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.ink), color: AppColors.ink)),
      ],
    ),
  );
}

class _DiscussBar extends StatelessWidget {
  const _DiscussBar({required this.project});
  final ShowcaseProject project;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(color: AppColors.surface, border: Border(top: BorderSide(color: AppColors.line))),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(context.s(24), context.s(12), context.s(24), context.s(10)),
        child: RakButton(
          label: 'Discuss a similar project',
          onPressed: () {
            final uri = Uri(
              path: '/support',
              queryParameters: {
                'subject': project.title,
                'message': 'I would like to discuss a home like ${project.title} (${project.styleLabel}).',
              },
            );
            context.push(uri.toString());
          },
        ),
      ),
    ),
  );
}
