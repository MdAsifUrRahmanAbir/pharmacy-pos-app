import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/session/access_guard.dart';
import '../../../../core/widgets/common/pill_button.dart';
import '../../../../core/widgets/common/search_field.dart';
import '../../../../core/widgets/utility/custom_bottom_sheet.dart';
import '../../../../core/widgets/utility/fade_slide_in.dart';
import '../../../../core/widgets/utility/skeleton.dart';
import '../../../common_models/supplier_model.dart';
import '../../data/repositories/suppliers_repository.dart';
import 'supplier_form_sheet.dart';
import 'supplier_tile.dart';

/// Search suppliers or add a new one. Pops with the chosen [SupplierModel].
class SupplierPickerSheet extends ConsumerStatefulWidget {
  final String? selectedId;

  const SupplierPickerSheet({super.key, this.selectedId});

  static Future<SupplierModel?> show(BuildContext context, {String? selectedId}) {
    return CustomBottomSheet.show<SupplierModel>(
      context,
      title: AppStrings.selectSupplier,
      child: SupplierPickerSheet(selectedId: selectedId),
    );
  }

  @override
  ConsumerState<SupplierPickerSheet> createState() => _SupplierPickerSheetState();
}

class _SupplierPickerSheetState extends ConsumerState<SupplierPickerSheet> {
  String _query = '';

  Future<void> _addNew() async {
    if (!AccessGuard.canManage(context, ref)) return;
    final created = await CustomBottomSheet.show<SupplierModel>(
      context,
      title: AppStrings.newSupplier,
      child: SupplierFormSheet(
        onSubmit: (draft, openingDue) =>
            ref.read(suppliersRepositoryProvider).addSupplier(draft, openingDue: openingDue),
      ),
    );
    if (created != null && mounted) Navigator.of(context).pop(created);
  }

  @override
  Widget build(BuildContext context) {
    final suppliers = ref.watch(suppliersStreamProvider);
    final height = MediaQuery.sizeOf(context).height * 0.6;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: SearchField(
                hint: AppStrings.searchSuppliersHint,
                onChanged: (q) => setState(() => _query = q.trim().toLowerCase()),
              ),
            ),
            const SizedBox(width: AppSizes.sm),
            PillButton(label: AppStrings.newLabel, icon: Icons.add_rounded, filled: true, onTap: _addNew),
          ],
        ),
        const SizedBox(height: AppSizes.md),
        SizedBox(
          height: height,
          child: suppliers.when(
            loading: () => const SkeletonList(padding: EdgeInsets.zero),
            error: (e, _) => Center(child: Text(e.toString())),
            data: (list) {
              final visible = list.where((s) => matchesSupplier(s, _query)).toList();
              if (visible.isEmpty) {
                return Center(
                  child: PillButton(label: AppStrings.addSupplier, icon: Icons.add_business_outlined, onTap: _addNew),
                );
              }
              return ListView.separated(
                itemCount: visible.length,
                separatorBuilder: (_, _) => const SizedBox(height: AppSizes.sm),
                itemBuilder: (context, i) => FadeSlideIn(
                  index: i,
                  child: SupplierTile(
                    supplier: visible[i],
                    selected: visible[i].id == widget.selectedId,
                    onTap: () => Navigator.of(context).pop(visible[i]),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Name, company or phone contains [query] (already lower-cased).
bool matchesSupplier(SupplierModel s, String query) {
  if (query.isEmpty) return true;
  return s.name.toLowerCase().contains(query) || s.company.toLowerCase().contains(query) || s.phone.contains(query);
}
