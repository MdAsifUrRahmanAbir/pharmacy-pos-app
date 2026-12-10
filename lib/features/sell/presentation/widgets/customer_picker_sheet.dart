import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/session/access_guard.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/common/pill_button.dart';
import '../../../../core/widgets/common/search_field.dart';
import '../../../../core/widgets/utility/custom_bottom_sheet.dart';
import '../../../../core/widgets/utility/fade_slide_in.dart';
import '../../../../core/widgets/utility/skeleton.dart';
import '../../../common_models/customer_model.dart';
import '../../../customers/data/repositories/customers_repository.dart';
import '../../../customers/presentation/widgets/customer_form_sheet.dart';
import '../../../customers/presentation/widgets/customer_tile.dart';

/// Search existing customers or add a new one without leaving checkout.
/// Pops with the chosen [CustomerModel].
class CustomerPickerSheet extends ConsumerStatefulWidget {
  final String? selectedId;

  const CustomerPickerSheet({super.key, this.selectedId});

  @override
  ConsumerState<CustomerPickerSheet> createState() => _CustomerPickerSheetState();
}

class _CustomerPickerSheetState extends ConsumerState<CustomerPickerSheet> {
  String _query = '';

  Future<void> _addNew() async {
    if (!AccessGuard.canWrite(context, ref)) return;
    final created = await CustomBottomSheet.show<CustomerModel>(
      context,
      title: AppStrings.newCustomer,
      child: CustomerFormSheet(
        onSubmit: (draft) => ref.read(customersRepositoryProvider).addCustomer(draft),
      ),
    );
    if (created != null && mounted) Navigator.of(context).pop(created);
  }

  @override
  Widget build(BuildContext context) {
    final customers = ref.watch(customersStreamProvider);
    final height = MediaQuery.sizeOf(context).height * 0.6;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: SearchField(
                hint: AppStrings.searchCustomersHint,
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
          child: customers.when(
            loading: () => const SkeletonList(padding: EdgeInsets.zero),
            error: (e, _) => Center(child: Text(e.toString())),
            data: (list) {
              final visible = list
                  .where((c) => _query.isEmpty || c.name.toLowerCase().contains(_query) || c.phone.contains(_query))
                  .toList();
              if (visible.isEmpty) {
                return Center(
                  child: PillButton(label: AppStrings.addCustomer, icon: Icons.person_add_alt_rounded, onTap: _addNew),
                );
              }
              return ListView.separated(
                itemCount: visible.length,
                separatorBuilder: (_, _) => const SizedBox(height: AppSizes.sm),
                itemBuilder: (context, i) => FadeSlideIn(
                  index: i,
                  child: CustomerTile(
                    customer: visible[i],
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
