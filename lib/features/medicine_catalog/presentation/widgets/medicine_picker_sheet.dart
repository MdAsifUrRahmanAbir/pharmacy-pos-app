import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/catalog.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/common/app_card.dart';
import '../../../../core/widgets/common/icon_bubble.dart';
import '../../../../core/widgets/common/search_field.dart';
import '../../../../core/widgets/utility/custom_bottom_sheet.dart';
import '../../data/medicine_catalog_repository.dart';

/// Search the bundled medicine database. Pops with the chosen
/// [MedicineEntry], which the Add medicine form uses to fill itself in.
class MedicinePickerSheet extends ConsumerStatefulWidget {
  const MedicinePickerSheet({super.key});

  static Future<MedicineEntry?> show(BuildContext context) {
    return CustomBottomSheet.show<MedicineEntry>(
      context,
      title: AppStrings.medicineDatabase,
      scrollable: false,
      child: const MedicinePickerSheet(),
    );
  }

  @override
  ConsumerState<MedicinePickerSheet> createState() => _MedicinePickerSheetState();
}

class _MedicinePickerSheetState extends ConsumerState<MedicinePickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(medicineCatalogProvider);
    final height = MediaQuery.sizeOf(context).height * 0.62;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(AppSizes.radiusFull),
          ),
          child: SearchField(hint: AppStrings.searchDatabaseHint, onChanged: (q) => setState(() => _query = q)),
        ),
        const SizedBox(height: AppSizes.md),
        SizedBox(
          height: height,
          child: catalog.when(
            loading: () => const _Hint(icon: Icons.hourglass_top_rounded, text: AppStrings.databaseLoading, busy: true),
            error: (e, _) => _Hint(icon: Icons.error_outline_rounded, text: e.toString()),
            data: (db) {
              if (_query.trim().isEmpty) {
                return const _Hint(icon: Icons.medication_outlined, text: AppStrings.databaseStartTyping);
              }
              final results = db.search(_query);
              if (results.isEmpty) {
                return const _Hint(icon: Icons.search_off_rounded, text: AppStrings.databaseNoResult);
              }
              return ListView.separated(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                itemCount: results.length,
                separatorBuilder: (_, _) => const SizedBox(height: AppSizes.sm),
                itemBuilder: (context, i) =>
                    _MedicineResultTile(entry: results[i], onTap: () => Navigator.of(context).pop(results[i])),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _MedicineResultTile extends StatelessWidget {
  final MedicineEntry entry;
  final VoidCallback onTap;

  const _MedicineResultTile({required this.entry, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSizes.smd),
      onTap: onTap,
      child: Row(
        children: [
          IconBubble(icon: Catalog.iconForCategory(entry.category)),
          const SizedBox(width: AppSizes.smd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: entry.brand, style: AppTextStyles.titleBold),
                      TextSpan(text: '  ${entry.strength}', style: AppTextStyles.caption),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSizes.xxs),
                Text(
                  entry.generic,
                  style: AppTextStyles.caption.copyWith(color: AppColors.generic, fontWeight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${entry.form} · ${entry.manufacturer}',
                  style: AppTextStyles.caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (entry.mrp > 0) ...[
            const SizedBox(width: AppSizes.sm),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(CurrencyFormatter.format(entry.mrp), style: AppTextStyles.title),
                Text('${AppStrings.perUnit} ${entry.unit}', style: AppTextStyles.caption),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool busy;

  const _Hint({required this.icon, required this.text, this.busy = false});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (busy)
              const SizedBox.square(dimension: AppSizes.iconLg, child: CircularProgressIndicator(strokeWidth: 2.5))
            else
              Icon(icon, size: AppSizes.iconLg, color: AppColors.textHint),
            const SizedBox(height: AppSizes.smd),
            Text(text, textAlign: TextAlign.center, style: AppTextStyles.bodySecondary),
          ],
        ),
      ),
    );
  }
}
