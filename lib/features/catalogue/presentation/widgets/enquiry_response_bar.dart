import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/features/catalogue/presentation/cubit/enquiry_detail_cubit.dart';
import 'package:rak_customer/shared/widgets/rak_button.dart';
import 'package:rak_customer/shared/widgets/rak_text_field.dart';

class EnquiryDetailBottomBar extends StatelessWidget {
  const EnquiryDetailBottomBar({
    super.key,
    required this.canRespond,
    required this.busy,
    required this.onAccept,
    required this.onDecline,
    required this.onBackToShop,
  });

  final bool canRespond;
  final bool busy;
  final VoidCallback onAccept;
  final VoidCallback onDecline;
  final VoidCallback onBackToShop;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: AppColors.surface,
      border: Border(top: BorderSide(color: AppColors.line)),
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          context.s(20),
          context.s(12),
          context.s(20),
          context.s(10),
        ),
        child: canRespond
            ? Row(
                children: [
                  Expanded(
                    child: RakButton(
                      label: 'Decline',
                      style: RakButtonStyle.secondary,
                      onPressed: busy ? null : onDecline,
                    ),
                  ),
                  SizedBox(width: context.s(12)),
                  Expanded(
                    flex: 2,
                    child: RakButton(
                      label: busy ? 'Submitting…' : 'Accept quote',
                      loading: busy,
                      onPressed: busy ? null : onAccept,
                    ),
                  ),
                ],
              )
            : RakButton(
                label: 'Back to shop',
                style: RakButtonStyle.secondary,
                onPressed: onBackToShop,
              ),
      ),
    ),
  );
}

Future<void> promptEnquiryResponse(
  BuildContext context, {
  required bool accept,
}) async {
  final controller = TextEditingController();
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(accept ? 'Accept quote' : 'Decline quote'),
      content: RakTextField(
        controller: controller,
        maxLines: 3,
        hintText: accept
            ? 'Optional note (e.g. Approved, please proceed.)'
            : 'Optional reason (e.g. Exceeds budget)',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(accept ? 'Accept' : 'Decline'),
        ),
      ],
    ),
  );
  final note = controller.text.trim();
  controller.dispose();
  if (confirmed != true || !context.mounted) return;
  final cubit = context.read<EnquiryDetailCubit>();
  if (accept) {
    await cubit.accept(notes: note.isEmpty ? null : note);
  } else {
    await cubit.decline(reason: note.isEmpty ? null : note);
  }
}
