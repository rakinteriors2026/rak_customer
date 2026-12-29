import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rak_customer/core/di/injection.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_text.dart';
import 'package:rak_customer/features/services/domain/entities/interior_service.dart';
import 'package:rak_customer/features/services/presentation/cubit/service_detail_cubit.dart';
import 'package:rak_customer/shared/widgets/app_error_state.dart';
import 'package:rak_customer/shared/widgets/app_loading.dart';
import 'package:rak_customer/shared/widgets/fig_text.dart';
import 'package:rak_customer/shared/widgets/rak_button.dart';
import 'package:rak_customer/shared/widgets/rak_page.dart';

const _serviceFallback =
    'https://images.unsplash.com/photo-1618221195710-dd6b41faaea6?auto=format&fit=crop&w=900&q=80';

class ServiceDetailPage extends StatelessWidget {
  const ServiceDetailPage({super.key, required this.serviceId});
  final String serviceId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<ServiceDetailCubit>()..load(serviceId),
      child: _ServiceDetailView(serviceId: serviceId),
    );
  }
}

class _ServiceDetailView extends StatelessWidget {
  const _ServiceDetailView({required this.serviceId});
  final String serviceId;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ServiceDetailCubit, ServiceDetailState>(
      builder: (context, state) => switch (state) {
        ServiceDetailLoading() => RakPage(
          title: 'Our service',
          subtitle: 'A RAK interior service',
          titleStyle: AppText.title.copyWith(fontSize: 16.5, fontWeight: FontWeight.w700),
          onBack: () => context.pop(),
          child: const AppLoading(),
        ),
        ServiceDetailError(:final message) => RakPage(
          title: 'Our service',
          subtitle: 'A RAK interior service',
          titleStyle: AppText.title.copyWith(fontSize: 16.5, fontWeight: FontWeight.w700),
          onBack: () => context.pop(),
          child: AppErrorState(message: message, onRetry: () => context.read<ServiceDetailCubit>().load(serviceId)),
        ),
        ServiceDetailLoaded(:final service) => RakPage(
          title: service.name,
          subtitle: service.tagline,
          titleStyle: AppText.title.copyWith(fontSize: 16.5, fontWeight: FontWeight.w700),
          onBack: () => context.pop(),
          bottomBar: _EnquireBar(service: service),
          child: _ServiceBody(service: service),
        ),
      },
    );
  }
}

class _ServiceBody extends StatelessWidget {
  const _ServiceBody({required this.service});
  final InteriorService service;

  @override
  Widget build(BuildContext context) {
    final fallback = Image.network(
      _serviceFallback,
      height: context.s(200),
      width: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => ColoredBox(color: AppColors.soft, child: SizedBox(height: context.s(200), width: double.infinity)),
    );
    final src = service.heroAsset.trim();
    final photo = src.startsWith('http')
        ? Image.network(src, height: context.s(200), width: double.infinity, fit: BoxFit.cover, errorBuilder: (_, _, _) => fallback)
        : Image.asset(src, height: context.s(200), width: double.infinity, fit: BoxFit.cover, errorBuilder: (_, _, _) => fallback);

    return ListView(
      padding: context.figPagePadding,
      children: [
        ClipRRect(borderRadius: BorderRadius.circular(context.s(16)), child: photo),
        SizedBox(height: context.s(16)),
        FigText(service.summary, style: AppText.title.copyWith(fontSize: 15.5, fontWeight: FontWeight.w700, color: AppColors.ink), color: AppColors.ink),
        SizedBox(height: context.s(14)),
        Row(
          children: [
            _Stat(icon: CupertinoIcons.tag, label: 'From', value: service.startingPriceLabel),
            SizedBox(width: context.s(10)),
            _Stat(icon: CupertinoIcons.clock, label: 'Typical time', value: service.durationLabel),
          ],
        ),
        SizedBox(height: context.s(20)),
        FigText('About this service', style: AppText.label.copyWith(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.ink), color: AppColors.ink),
        SizedBox(height: context.s(6)),
        FigText(service.description, style: AppText.caption.copyWith(fontSize: 12.5, height: 1.5), color: AppColors.muted),
        SizedBox(height: context.s(20)),
        FigText("What's included", style: AppText.label.copyWith(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.ink), color: AppColors.ink),
        SizedBox(height: context.s(10)),
        Container(
          padding: EdgeInsets.all(context.s(14)),
          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(context.s(16)), border: Border.all(color: AppColors.line)),
          child: Column(
            children: [
              for (var i = 0; i < service.highlights.length; i++) ...[
                if (i > 0) SizedBox(height: context.s(10)),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(CupertinoIcons.checkmark_circle_fill, size: context.s(15), color: AppColors.brass),
                    SizedBox(width: context.s(10)),
                    Expanded(child: FigText(service.highlights[i], style: AppText.caption.copyWith(fontSize: 12, color: AppColors.ink), color: AppColors.ink)),
                  ],
                ),
              ],
            ],
          ),
        ),
        SizedBox(height: context.s(22)),
        FigText('How it works', style: AppText.label.copyWith(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.ink), color: AppColors.ink),
        SizedBox(height: context.s(3)),
        FigText('A simple, guided flow from start to finish.', style: AppText.caption2.copyWith(fontSize: 11), color: AppColors.muted),
        SizedBox(height: context.s(12)),
        Container(
          padding: EdgeInsets.all(context.s(16)),
          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(context.s(16)), border: Border.all(color: AppColors.line)),
          child: Column(
            children: [
              for (var i = 0; i < service.steps.length; i++)
                _StepRow(index: i + 1, step: service.steps[i], isLast: i == service.steps.length - 1),
            ],
          ),
        ),
        SizedBox(height: context.s(12)),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label, value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: EdgeInsets.all(context.s(14)),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(context.s(14)), border: Border.all(color: AppColors.line)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: context.s(12), color: AppColors.brass),
              SizedBox(width: context.s(5)),
              FigText(label, style: AppText.caption2.copyWith(fontSize: 10.5), color: AppColors.muted),
            ],
          ),
          SizedBox(height: context.s(5)),
          FigText(value, style: AppText.caption.copyWith(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.ink), color: AppColors.ink),
        ],
      ),
    ),
  );
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.index, required this.step, required this.isLast});
  final int index;
  final ServiceStep step;
  final bool isLast;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: context.s(26),
              height: context.s(26),
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: AppColors.soft, shape: BoxShape.circle),
              child: Text('$index', style: AppText.caption2.copyWith(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.brass)),
            ),
            if (!isLast) Expanded(child: Container(width: 1.5, color: AppColors.line)),
          ],
        ),
        SizedBox(width: context.s(12)),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : context.s(16)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: context.s(3)),
                FigText(step.title, style: AppText.caption.copyWith(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.ink), color: AppColors.ink),
                SizedBox(height: context.s(2)),
                FigText(step.detail, style: AppText.caption2.copyWith(fontSize: 11, height: 1.4), color: AppColors.muted),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _EnquireBar extends StatelessWidget {
  const _EnquireBar({required this.service});
  final InteriorService service;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(color: AppColors.surface, border: Border(top: BorderSide(color: AppColors.line))),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(context.s(24), context.s(12), context.s(24), context.s(10)),
        child: RakButton(
          label: 'Enquire about ${service.name}',
          onPressed: () {
            final uri = Uri(
              path: '/support',
              queryParameters: {
                'subject': service.name,
                'message': 'I would like to know more about your ${service.name} service.',
              },
            );
            context.push(uri.toString());
          },
        ),
      ),
    ),
  );
}
