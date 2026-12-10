import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/catalog.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/common/form_section.dart';
import '../../../../core/widgets/common/primary_button.dart';
import '../../../../core/widgets/common/primary_input_field.dart';
import '../../../../core/widgets/common/app_card.dart';
import '../../../../core/widgets/common/icon_bubble.dart';
import '../../../../core/widgets/utility/custom_snackbar.dart';
import '../../../../core/widgets/utility/fade_slide_in.dart';
import '../../../medicine_catalog/data/medicine_catalog_repository.dart';
import '../../../medicine_catalog/presentation/widgets/medicine_picker_sheet.dart';
import '../../../barcode_scanner/presentation/screens/barcode_scanner_screen.dart';
import '../../../common_models/product_model.dart';
import '../../../common_models/stock_batch.dart';
import '../../../common_models/supplier_model.dart';
import '../../../common_models/supplier_transaction_model.dart';
import '../../../suppliers/presentation/widgets/supplier_purchase_fields.dart';
import 'stock_lots_editor.dart';

/// Add / edit product form. Owns its text controllers; hands a finished
/// [ProductModel] to [onSubmit] (which saves it), plus the optional
/// supplier purchase for a new product's opening stock.
class ProductForm extends StatefulWidget {
  final ProductModel? initial;
  final List<String> existingCategories;
  final Future<void> Function(ProductModel product, SupplierPurchase? purchase) onSubmit;

  const ProductForm({
    super.key,
    this.initial,
    required this.existingCategories,
    required this.onSubmit,
  });

  @override
  State<ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends State<ProductForm> {
  final _formKey = GlobalKey<FormState>();
  late final ProductModel? _p = widget.initial;
  late final _name = TextEditingController(text: _p?.name);
  late final _category = TextEditingController(text: _p?.category ?? Catalog.productCategories.first);
  late final _barcode = TextEditingController(text: _p?.barcode);
  late final _generic = TextEditingController(text: _p?.genericName);
  late final _strength = TextEditingController(text: _p?.strength);
  late final _manufacturer = TextEditingController(text: _p?.manufacturer);
  late final _rack = TextEditingController(text: _p?.rackLocation);
  late bool _rx = _p?.prescriptionRequired ?? false;
  late final _price = TextEditingController(text: _p == null ? '' : CurrencyFormatter.qty(_p.price));
  late final _cost = TextEditingController(text: _p == null || _p.cost == 0 ? '' : CurrencyFormatter.qty(_p.cost));
  late final _lowAlert = TextEditingController(text: CurrencyFormatter.qty(_p?.lowStockAlert ?? 5));
  late String _unit = _p?.unit ?? Catalog.units.first;
  late bool _trackStock = _p?.trackStock ?? true;
  late final List<LotDraft> _lots = () {
    final existing = _p?.stockBatches ?? const [];
    return existing.isEmpty ? [LotDraft.empty()] : [for (final b in existing) LotDraft.fromBatch(b)];
  }();
  late final _supplier = SupplierPurchaseController(
    supplier: _p == null || _p.supplierId.isEmpty
        ? null
        : SupplierModel(id: _p.supplierId, name: _p.supplierName, createdAt: _p.createdAt),
  );
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [
      _name,
      _category,
      _barcode,
      _generic,
      _strength,
      _manufacturer,
      _rack,
      _price,
      _cost,
      _lowAlert,
      for (final l in _lots) l.qty,
    ]) {
      c.dispose();
    }
    _supplier.dispose();
    super.dispose();
  }

  /// Opening stock × cost price — the default bill for a new product.
  double get _suggestedBill {
    if (!_trackStock) return 0;
    final qty = _lots.fold<double>(0, (s, l) => s + l.quantity);
    return qty * Validators.toDouble(_cost.text);
  }

  List<String> get _categorySuggestions {
    final all = <String>{...widget.existingCategories, ...Catalog.productCategories};
    return all.toList();
  }

  Future<void> _scanBarcode() async {
    final code = await BarcodeScannerScreen.scanOnce(context);
    if (code != null) setState(() => _barcode.text = code);
  }

  /// Fills the form from the bundled medicine database.
  Future<void> _pickFromDatabase() async {
    FocusScope.of(context).unfocus();
    final e = await MedicinePickerSheet.show(context);
    if (e == null || !mounted) return;
    setState(() => _applyEntry(e));
    CustomSnackBar.success(context, AppStrings.filledFromDatabase);
  }

  void _applyEntry(MedicineEntry e) {
    _name.text = e.brand;
    _category.text = e.category;
    _generic.text = e.generic;
    _strength.text = e.strength;
    _manufacturer.text = e.manufacturer;
    _unit = e.unit;
    if (e.mrp > 0) _price.text = CurrencyFormatter.qty(e.mrp);
  }

  void _addLot() => setState(() => _lots.add(LotDraft.empty()));

  void _removeLot(LotDraft lot) {
    setState(() => _lots.remove(lot));
    // Dispose after the row is gone from the tree.
    WidgetsBinding.instance.addPostFrameCallback((_) => lot.qty.dispose());
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    final now = DateTime.now();
    final batches = _trackStock ? [for (final l in _lots) if (l.quantity > 0) l.toBatch()] : const <StockBatch>[];
    final supplier = _supplier.supplier;
    final product = ProductModel(
      id: _p?.id ?? '',
      name: _name.text.trim(),
      category: _category.text.trim().isEmpty ? Catalog.productCategories.first : _category.text.trim(),
      barcode: _barcode.text.trim(),
      unit: _unit,
      price: Validators.toDouble(_price.text),
      cost: Validators.toDouble(_cost.text),
      stock: _trackStock ? batches.fold<double>(0, (s, b) => s + b.qty) : 0,
      lowStockAlert: Validators.toDouble(_lowAlert.text, fallback: 5),
      trackStock: _trackStock,
      genericName: _generic.text.trim(),
      strength: _strength.text.trim(),
      manufacturer: _manufacturer.text.trim(),
      rackLocation: _rack.text.trim(),
      prescriptionRequired: _rx,
      supplierId: supplier?.id ?? '',
      supplierName: supplier?.name ?? '',
      batches: batches,
      createdAt: _p?.createdAt ?? now,
      updatedAt: now,
    );
    try {
      // Opening stock bought from the supplier (new products only).
      final purchase = _p == null ? _supplier.result(suggestedTotal: _suggestedBill) : null;
      await widget.onSubmit(product, purchase);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final price = Validators.toDouble(_price.text);
    final cost = Validators.toDouble(_cost.text);
    final margin = price - cost;

    return Form(
      key: _formKey,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(AppSizes.mdl, AppSizes.xs, AppSizes.mdl, AppSizes.lg),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                if (_p == null) ...[
                  FadeSlideIn(index: 0, child: _DatabaseCard(onTap: _pickFromDatabase)),
                  const SizedBox(height: AppSizes.smd),
                ],
                FadeSlideIn(
                  index: 0,
                  child: FormSection(
                    title: AppStrings.basicInfo,
                    icon: Icons.medication_outlined,
                    children: [
                      PrimaryInputField(
                        label: AppStrings.productName,
                        hint: AppStrings.productNameHint,
                        controller: _name,
                        validator: Validators.required,
                        textCapitalization: TextCapitalization.words,
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          PrimaryInputField(
                            label: AppStrings.category,
                            controller: _category,
                            textCapitalization: TextCapitalization.words,
                            onChanged: (_) => setState(() {}),
                          ),
                          const SizedBox(height: AppSizes.sm),
                          SizedBox(
                            height: AppSizes.circleButton - AppSizes.sm,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: _categorySuggestions.length,
                              separatorBuilder: (_, _) => const SizedBox(width: AppSizes.xs),
                              itemBuilder: (context, i) {
                                final c = _categorySuggestions[i];
                                final selected = _category.text.trim() == c;
                                return ChoiceChip(
                                  label: Text(c),
                                  selected: selected,
                                  showCheckmark: false,
                                  selectedColor: AppColors.primarySoft,
                                  backgroundColor: AppColors.background,
                                  side: BorderSide(color: selected ? AppColors.primaryBorder : AppColors.background),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusFull)),
                                  onSelected: (_) => setState(() => _category.text = c),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                      PrimaryInputField(
                        label: AppStrings.barcodeOptional,
                        hint: AppStrings.barcodeHint,
                        controller: _barcode,
                        suffixIcon: IconButton(
                          tooltip: AppStrings.scan,
                          icon: const Icon(Icons.qr_code_scanner_rounded, color: AppColors.primary),
                          onPressed: _scanBarcode,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSizes.smd),
                FadeSlideIn(
                  index: 1,
                  child: FormSection(
                    title: AppStrings.medicineDetails,
                    icon: Icons.science_outlined,
                    children: [
                      PrimaryInputField(
                        label: AppStrings.genericName,
                        hint: AppStrings.genericNameHint,
                        controller: _generic,
                        textCapitalization: TextCapitalization.words,
                      ),
                      PrimaryInputField(
                        label: AppStrings.strength,
                        hint: AppStrings.strengthHint,
                        controller: _strength,
                      ),
                      PrimaryInputField(
                        label: AppStrings.manufacturer,
                        hint: AppStrings.manufacturerHint,
                        controller: _manufacturer,
                        textCapitalization: TextCapitalization.words,
                      ),
                      PrimaryInputField(
                        label: AppStrings.rackLocation,
                        hint: AppStrings.rackLocationHint,
                        controller: _rack,
                        textCapitalization: TextCapitalization.characters,
                      ),
                      LabeledSwitch(
                        title: AppStrings.prescriptionRequired,
                        subtitle: AppStrings.prescriptionRequiredHint,
                        value: _rx,
                        onChanged: (v) => setState(() => _rx = v),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSizes.smd),
                FadeSlideIn(
                  index: 1,
                  child: FormSection(
                    title: AppStrings.pricing,
                    icon: Icons.sell_outlined,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: PrimaryInputField(
                              label: AppStrings.sellingPriceMrp,
                              hint: '0',
                              controller: _price,
                              prefixText: '${CurrencyFormatter.symbol} ',
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              inputFormatters: PrimaryInputField.decimalFormatters,
                              validator: Validators.positiveNumber,
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                          const SizedBox(width: AppSizes.smd),
                          Expanded(
                            child: PrimaryInputField(
                              label: AppStrings.costPrice,
                              hint: '0',
                              controller: _cost,
                              prefixText: '${CurrencyFormatter.symbol} ',
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              inputFormatters: PrimaryInputField.decimalFormatters,
                              validator: Validators.nonNegativeNumber,
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                        ],
                      ),
                      if (price > 0 && cost > 0)
                        Text(
                          '${AppStrings.profitPerUnit}: ${CurrencyFormatter.format(margin)}'
                          '  (${(margin / price * 100).toStringAsFixed(0)}%)',
                          style: AppTextStyles.label.copyWith(
                            color: margin >= 0 ? AppColors.success : AppColors.error,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSizes.smd),
                FadeSlideIn(
                  index: 2,
                  child: FormSection(
                    title: AppStrings.stock,
                    icon: Icons.warehouse_outlined,
                    children: [
                      DropdownField<String>(
                        label: AppStrings.unit,
                        value: _unit,
                        items: Catalog.units.contains(_unit) ? Catalog.units : [...Catalog.units, _unit],
                        itemLabel: (u) => u,
                        onChanged: (u) => setState(() => _unit = u ?? _unit),
                      ),
                      LabeledSwitch(
                        title: AppStrings.trackStock,
                        subtitle: AppStrings.trackStockHint,
                        value: _trackStock,
                        onChanged: (v) => setState(() => _trackStock = v),
                      ),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOut,
                        child: !_trackStock
                            ? const SizedBox(width: double.infinity)
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  PrimaryInputField(
                                    label: AppStrings.lowStockAlert,
                                    controller: _lowAlert,
                                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                    inputFormatters: PrimaryInputField.decimalFormatters,
                                    validator: Validators.nonNegativeNumber,
                                  ),
                                  const SizedBox(height: AppSizes.md),
                                  StockLotsEditor(
                                    lots: _lots,
                                    unit: _unit,
                                    qtyLabel: _p == null ? AppStrings.openingStock : AppStrings.currentStock,
                                    onChanged: () => setState(() {}),
                                    onAdd: _addLot,
                                    onRemove: _removeLot,
                                  ),
                                ],
                              ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSizes.smd),
                FadeSlideIn(
                  index: 3,
                  child: FormSection(
                    title: AppStrings.supplier,
                    icon: Icons.local_shipping_outlined,
                    children: [
                      SupplierPurchaseFields(
                        controller: _supplier,
                        suggestedTotal: _suggestedBill,
                        showPurchase: _p == null,
                        hint: AppStrings.defaultSupplierHint,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSizes.mdl, AppSizes.sm, AppSizes.mdl, AppSizes.md),
            child: PrimaryButton(
              label: _p == null ? AppStrings.saveProduct : AppStrings.saveChanges,
              icon: Icons.check_rounded,
              loading: _saving,
              onPressed: _submit,
            ),
          ),
        ],
      ),
    );
  }
}

/// "Pick from medicine database" call-to-action at the top of a new medicine.
class _DatabaseCard extends StatelessWidget {
  final VoidCallback onTap;
  const _DatabaseCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      selected: true,
      color: AppColors.primarySoft,
      padding: const EdgeInsets.all(AppSizes.md),
      onTap: onTap,
      child: const Row(
        children: [
          IconBubble(icon: Icons.manage_search_rounded, color: AppColors.textOnPrimary, background: AppColors.primary),
          SizedBox(width: AppSizes.smd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppStrings.pickFromDatabase, style: AppTextStyles.titleBold),
                SizedBox(height: AppSizes.xxs),
                Text(AppStrings.pickFromDatabaseHint, style: AppTextStyles.caption),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: AppColors.primary),
        ],
      ),
    );
  }
}
