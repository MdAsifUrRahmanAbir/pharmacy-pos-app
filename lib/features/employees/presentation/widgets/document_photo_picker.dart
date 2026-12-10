import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_durations.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/utility/custom_snackbar.dart';
import '../../../../core/widgets/utility/tap_scale.dart';

/// Optional NID / document photo. Images are downscaled and compressed on
/// pick, then kept as base64 (≈60–150 KB) inside the employee document —
/// no Firebase Storage needed. [onChanged] receives '' when removed.
class DocumentPhotoPicker extends StatelessWidget {
  final String base64Image;
  final ValueChanged<String> onChanged;

  const DocumentPhotoPicker({super.key, required this.base64Image, required this.onChanged});

  /// Keeps docs well under Firestore's 1 MiB document limit.
  static const int _maxBytes = 700 * 1024;

  Future<void> _pick(BuildContext context, ImageSource source) async {
    try {
      final file = await ImagePicker().pickImage(source: source, maxWidth: 1000, imageQuality: 55);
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

  void _chooseSource(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppSizes.radiusXl)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSizes.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined, color: AppColors.primary),
                title: const Text(AppStrings.takePhoto),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pick(context, ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined, color: AppColors.primary),
                title: const Text(AppStrings.chooseFromGallery),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pick(context, ImageSource.gallery);
                },
              ),
              if (base64Image.isNotEmpty)
                ListTile(
                  leading: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                  title: const Text(AppStrings.removePhoto, style: TextStyle(color: AppColors.error)),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    onChanged('');
                  },
                ),
            ],
          ),
        ),
      ),
    );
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

    return TapScale(
      onTap: () => _chooseSource(context),
      child: AnimatedContainer(
        duration: AppDurations.medium,
        height: AppSizes.docPreviewHeight,
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
          border: Border.all(color: AppColors.border, width: AppSizes.borderThick),
        ),
        child: bytes == null
            ? const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_a_photo_outlined, color: AppColors.primary, size: AppSizes.iconLg),
                  SizedBox(height: AppSizes.sm),
                  Text(AppStrings.addDocumentPhoto, style: AppTextStyles.label),
                  Text(AppStrings.documentPhotoHint, style: AppTextStyles.caption),
                ],
              )
            : Stack(
                fit: StackFit.expand,
                children: [
                  Image.memory(bytes, fit: BoxFit.cover),
                  Positioned(
                    right: AppSizes.sm,
                    bottom: AppSizes.sm,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: AppSizes.smd, vertical: AppSizes.xs),
                      decoration: BoxDecoration(
                        color: AppColors.scrim,
                        borderRadius: BorderRadius.circular(AppSizes.radiusFull),
                      ),
                      child: const Text(
                        AppStrings.change,
                        style: TextStyle(color: AppColors.textOnPrimary, fontSize: AppSizes.fontSm),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
