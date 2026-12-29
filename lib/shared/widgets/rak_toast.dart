import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_text.dart';

enum RakToastType { success, error, info }

class RakToast {
  const RakToast._();

  static OverlayEntry? _activeEntry;
  static Timer? _dismissTimer;

  static void success(BuildContext context, String message) {
    show(context, message: message, type: RakToastType.success);
  }

  static void error(BuildContext context, String message) {
    show(context, message: message, type: RakToastType.error);
  }

  static void info(BuildContext context, String message) {
    show(context, message: message, type: RakToastType.info);
  }

  static void show(
    BuildContext context, {
    required String message,
    RakToastType type = RakToastType.info,
    Duration duration = const Duration(seconds: 3),
  }) {
    final trimmed = message.trim();
    if (trimmed.isEmpty) return;

    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    dismiss();

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (overlayContext) => _ToastOverlay(
        message: trimmed,
        type: type,
        onDismiss: () {
          if (_activeEntry == entry) {
            dismiss();
          }
        },
      ),
    );

    _activeEntry = entry;
    overlay.insert(entry);
    _dismissTimer = Timer(duration, dismiss);
  }

  static void dismiss() {
    _dismissTimer?.cancel();
    _dismissTimer = null;
    _activeEntry?.remove();
    _activeEntry = null;
  }
}

class _ToastOverlay extends StatefulWidget {
  const _ToastOverlay({
    required this.message,
    required this.type,
    required this.onDismiss,
  });

  final String message;
  final RakToastType type;
  final VoidCallback onDismiss;

  @override
  State<_ToastOverlay> createState() => _ToastOverlayState();
}

class _ToastOverlayState extends State<_ToastOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _slide;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, -0.35),
      end: Offset.zero,
    ).animate(curved);
    _fade = curved;
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (accent, icon) = switch (widget.type) {
      RakToastType.success => (
        const Color(0xFF2E7D52),
        CupertinoIcons.check_mark_circled_solid,
      ),
      RakToastType.error => (
        AppColors.destructive,
        CupertinoIcons.exclamationmark_circle_fill,
      ),
      RakToastType.info => (AppColors.brass, CupertinoIcons.info_circle_fill),
    };

    return Positioned(
      top: MediaQuery.paddingOf(context).top + context.s(12),
      left: context.s(16),
      right: context.s(16),
      child: Material(
        color: Colors.transparent,
        child: SlideTransition(
          position: _slide,
          child: FadeTransition(
            opacity: _fade,
            child: Dismissible(
              key: ValueKey(widget.message),
              direction: DismissDirection.up,
              onDismissed: (_) => widget.onDismiss(),
              child: GestureDetector(
                onTap: widget.onDismiss,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: context.s(14),
                    vertical: context.s(12),
                  ),
                  decoration: BoxDecoration(
                    color: Color.alphaBlend(
                      accent.withValues(alpha: 0.08),
                      AppColors.surface,
                    ),
                    borderRadius: BorderRadius.circular(context.s(14)),
                    border: Border.all(
                      color: accent.withValues(alpha: 0.35),
                      width: 1,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x16000000),
                        blurRadius: 16,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: context.s(30),
                        height: context.s(30),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(icon, color: accent, size: context.s(17)),
                      ),
                      SizedBox(width: context.s(12)),
                      Expanded(
                        child: Text(
                          widget.message,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body
                              .fig(context)
                              .copyWith(
                                color: AppColors.ink,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                              ),
                        ),
                      ),
                      SizedBox(width: context.s(8)),
                      Icon(
                        CupertinoIcons.xmark,
                        size: context.s(14),
                        color: AppColors.muted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
