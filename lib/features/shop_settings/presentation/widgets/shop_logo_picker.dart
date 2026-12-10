import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/utility/custom_snackbar.dart';
import '../../../../core/widgets/utility/tap_scale.dart';

/// Shop logo for invoices. Downscaled on pick and kept as base64 inside
/// the settings document (no Firebase Storage). [onChanged] gets '' when
/// removed.
class ShopLogoPicker extends StatelessWidget {
  final String base64Image;
  final ValueChanged<String> onChanged;

  const ShopLogoPicker({super.key, required this.base64Image, required this.onChanged});

  /// Small enough to print fast on thermal printers and keep the settings
  /// doc light (it is read on every app start).
  static const int _maxBytes = 200 * 1024;

  Future<void> _pick(BuildContext context) async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 400,
        maxHeight: 400,
        imageQuality: 80,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (bytes.length > _maxBytes) {
        if (context.mounted) CustomSnackBar.error(context, AppStrings.errImageTooLarge);
        return;
      }
      onChanged(base64Encode(bytes));
    } catch (_) {
      if (context.mounted) CustomSnackBar.error(context, AppStrings.errImagePick);
    }
  }

  @override
  Widget build(BuildContext context) {
    Uint8List? bytes;
    if (base64Image.isNotEmpty) {
      try {
        bytes = base64Decode(base64Image);
      } catch (_) {
        bytes = null;
      }
    }

    return Row(
      children: [
        TapScale(
          onTap: () => _pick(context),
          child: Container(
            width: AppSizes.logoPreview,
            height: AppSizes.logoPreview,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(AppSizes.radiusLg),
              border: Border.all(color: AppColors.border, width: AppSizes.borderThick),
            ),
            child: bytes == null
                ? const Icon(Icons.add_photo_alternate_outlined, color: AppColors.primary, size: AppSizes.iconLg)
                : Image.memory(bytes, fit: BoxFit.contain),
          ),
        ),
        const SizedBox(width: AppSizes.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(AppStrings.shopLogo, style: AppTextStyles.title),
              const Text(AppStrings.shopLogoHint, style: AppTextStyles.caption),
              const SizedBox(height: AppSizes.xs),
              Wrap(
                spacing: AppSizes.sm,
                children: [
                  TextButton(
                    onPressed: () => _pick(context),
                    child: Text(bytes == null ? AppStrings.chooseLogo : AppStrings.change),
                  ),
                  if (bytes != null)
                    TextButton(
                      onPressed: () => onChanged(''),
                      style: TextButton.styleFrom(foregroundColor: AppColors.error),
                      child: const Text(AppStrings.removePhoto),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
