
import 'package:flutter/material.dart';
import 'package:library_app/theme/app_colors.dart';

class DefaultText extends StatefulWidget {
  final FormFieldValidator<String>? function;
  final TextEditingController? controller;
  final TextInputType kebotype;
  final TextStyle? tsy;
  final String hin;
  final String lab;
  final IconData preicon;
  final IconButton? suffi;
  final bool ispassw;
  final ValueChanged<String>? onChanged;

  const DefaultText({
    super.key,
    this.function,
    this.controller,
    this.kebotype = TextInputType.text,
    this.tsy,
    required this.hin,
    required this.lab,
    required this.preicon,
    this.suffi,
    this.ispassw = false,
    this.onChanged,
  });

  @override
  State<DefaultText> createState() => _DefaultTextState();
}

class _DefaultTextState extends State<DefaultText> {
  bool obscurePassword = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      validator: widget.function,
      keyboardType: widget.kebotype,
      obscureText: widget.ispassw && obscurePassword,
      textDirection: Directionality.of(context),
      textAlign: TextAlign.start,
      style: widget.tsy,
      onChanged: widget.onChanged,
      cursorColor: AppColors.secondary,

      decoration: InputDecoration(
        filled: true,
        fillColor: AppColors.card,

        hintText: widget.hin,
        hintStyle: const TextStyle(
          color: AppColors.greyText,
        ),

        labelText: widget.lab,
        labelStyle: const TextStyle(
          color: AppColors.greyText,
        ),

        floatingLabelStyle: const TextStyle(
          color: AppColors.secondary,
        ),

        prefixIcon: Icon(
          widget.preicon,
          color: AppColors.primary,
        ),

        suffixIcon: widget.ispassw
            ? IconButton(
          icon: Icon(
            obscurePassword
                ? Icons.visibility_off
                : Icons.visibility,
            color: AppColors.secondary,
          ),
          onPressed: () {
            setState(() {
              obscurePassword = !obscurePassword;
            });
          },
        )
            : widget.suffi,

        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 18,
        ),

        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: AppColors.divider,
            width: 1,
          ),
        ),

        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: AppColors.secondary,
            width: 1.8,
          ),
        ),

        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: AppColors.terracotta,
          ),
        ),

        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: AppColors.terracotta,
            width: 1.8,
          ),
        ),
      ),
    );
  }
}
