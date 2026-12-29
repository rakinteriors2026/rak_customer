import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_text.dart';
import 'package:rak_customer/shared/widgets/fig_text.dart';

enum RakTextFieldVariant { filled, underline }

class RakTextField extends StatelessWidget {
  const RakTextField({
    super.key,
    this.controller,
    this.focusNode,
    this.label,
    this.hintText,
    this.errorText,
    this.helperText,
    this.prefixIcon,
    this.prefixIconConstraints,
    this.suffixIcon,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.maxLength,
    this.minLines,
    this.maxLines = 1,
    this.enabled = true,
    this.readOnly = false,
    this.obscureText = false,
    this.style,
    this.onChanged,
    this.onSubmitted,
    this.variant = RakTextFieldVariant.filled,
  });

  const RakTextField.underline({
    super.key,
    this.controller,
    this.focusNode,
    this.label,
    this.hintText,
    this.errorText,
    this.helperText,
    this.prefixIcon,
    this.prefixIconConstraints,
    this.suffixIcon,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.maxLength,
    this.minLines,
    this.maxLines = 1,
    this.enabled = true,
    this.readOnly = false,
    this.obscureText = false,
    this.style,
    this.onChanged,
    this.onSubmitted,
  }) : variant = RakTextFieldVariant.underline;

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? label;
  final String? hintText;
  final String? errorText;
  final String? helperText;
  final Widget? prefixIcon;
  final BoxConstraints? prefixIconConstraints;
  final Widget? suffixIcon;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLength;
  final int? minLines;
  final int? maxLines;
  final bool enabled;
  final bool readOnly;
  final bool obscureText;
  final TextStyle? style;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final RakTextFieldVariant variant;

  @override
  Widget build(BuildContext context) {
    final decoration = variant == RakTextFieldVariant.underline
        ? _underlineDecoration(context)
        : InputDecoration(
            hintText: hintText,
            errorText: errorText,
            counterText: maxLength != null ? '' : null,
            prefixIcon: prefixIcon,
            prefixIconConstraints: prefixIconConstraints,
            suffixIcon: suffixIcon,
          );

    final field = TextField(
      controller: controller,
      focusNode: focusNode,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      inputFormatters: inputFormatters,
      maxLength: maxLength,
      minLines: minLines,
      maxLines: maxLines,
      enabled: enabled,
      readOnly: readOnly,
      obscureText: obscureText,
      style:
          style ??
          (variant == RakTextFieldVariant.underline
              ? AppText.label.fig(context)
              : null),
      decoration: decoration,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
    );

    if (label == null && helperText == null) return field;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) ...[
          FigText(
            label!,
            style: AppText.caption.copyWith(fontWeight: FontWeight.w500),
            color: AppColors.ink,
          ),
          if (variant == RakTextFieldVariant.filled)
            SizedBox(height: context.s(6)),
        ],
        field,
        if (helperText != null) ...[
          SizedBox(height: context.s(4)),
          FigText(helperText!, style: AppText.caption),
        ],
      ],
    );
  }

  InputDecoration _underlineDecoration(BuildContext context) {
    final line = UnderlineInputBorder(
      borderSide: BorderSide(color: AppColors.line, width: context.s(1)),
    );
    return InputDecoration(
      isDense: true,
      filled: false,
      hintText: hintText,
      errorText: errorText,
      counterText: maxLength != null ? '' : null,
      prefixIcon: prefixIcon,
      prefixIconConstraints: prefixIconConstraints,
      suffixIcon: suffixIcon,
      contentPadding: EdgeInsets.symmetric(vertical: context.s(8)),
      border: line,
      enabledBorder: line,
      focusedBorder: line.copyWith(
        borderSide: BorderSide(color: AppColors.ink, width: context.s(1.0)),
      ),
    );
  }
}
