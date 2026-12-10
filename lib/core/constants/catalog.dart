import 'package:flutter/material.dart';

/// Static lists the forms offer as suggestions: medicine units, dosage
/// forms, expense categories and the pharmacy types the app targets.
class Catalog {
  Catalog._();

  static const List<String> units = [
    'pcs',
    'tablet',
    'capsule',
    'strip',
    'box',
    'bottle',
    'vial',
    'ampoule',
    'tube',
    'sachet',
    'pack',
    'ml',
    'g',
    'service',
  ];

  /// Units where fractional quantities make sense.
  static const List<String> fractionalUnits = ['ml', 'g'];

  /// Dosage forms — the "category" of a medicine.
  static const List<String> productCategories = [
    'Tablet',
    'Capsule',
    'Syrup',
    'Suspension',
    'Injection',
    'Drops',
    'Cream',
    'Ointment',
    'Gel',
    'Inhaler',
    'Suppository',
    'Powder',
    'IV Fluid',
    'Surgical',
    'Baby care',
    'Personal care',
    'Medical device',
    'Herbal',
    'Other',
  ];

  static const List<String> expenseCategories = [
    'Rent',
    'Utilities',
    'Salary',
    'Medicine purchase',
    'Transport',
    'Food',
    'Maintenance',
    'Marketing',
    'Other',
  ];

  /// Target shop types, emoji + label — used by Shop settings.
  static const List<(String, String)> businessTypes = [
    ('💊', 'Retail pharmacy'),
    ('🏥', 'Hospital / clinic pharmacy'),
    ('📦', 'Wholesale / distributor'),
    ('🌿', 'Herbal / Unani / Ayurvedic'),
    ('💧', 'Homeopathic pharmacy'),
    ('🩺', 'Surgical & medical devices'),
  ];

  static String emojiForBusiness(String type) {
    for (final b in businessTypes) {
      if (b.$2 == type) return b.$1;
    }
    return '💊';
  }

  /// Picks an icon for a product category by keyword, so user-typed
  /// categories still get a sensible icon.
  static IconData iconForCategory(String category) {
    final c = category.toLowerCase();
    if (c.contains('tablet') || c.contains('capsule') || c.contains('pill')) return Icons.medication_rounded;
    if (c.contains('syrup') || c.contains('suspension') || c.contains('liquid') || c.contains('solution')) {
      return Icons.local_drink_rounded;
    }
    if (c.contains('inject') || c.contains('vial') || c.contains('ampoule')) return Icons.vaccines_rounded;
    if (c.contains('drop')) return Icons.water_drop_outlined;
    if (c.contains('cream') || c.contains('ointment') || c.contains('gel') || c.contains('lotion')) {
      return Icons.sanitizer_outlined;
    }
    if (c.contains('inhal') || c.contains('spray')) return Icons.air_rounded;
    if (c.contains('iv') || c.contains('fluid') || c.contains('saline')) return Icons.bloodtype_outlined;
    if (c.contains('surgical') || c.contains('bandage')) return Icons.healing_rounded;
    if (c.contains('baby')) return Icons.child_care_rounded;
    if (c.contains('device') || c.contains('meter') || c.contains('machine')) return Icons.monitor_heart_outlined;
    if (c.contains('herb') || c.contains('unani') || c.contains('ayur')) return Icons.eco_outlined;
    if (c.contains('personal') || c.contains('cosmetic') || c.contains('care')) return Icons.spa_outlined;
    if (c.contains('powder') || c.contains('sachet')) return Icons.grain_rounded;
    if (c.contains('service')) return Icons.medical_services_outlined;
    return Icons.medication_outlined;
  }

  static IconData iconForExpense(String category) {
    final c = category.toLowerCase();
    if (c.contains('rent')) return Icons.home_work_outlined;
    if (c.contains('util') || c.contains('bill')) return Icons.bolt_rounded;
    if (c.contains('salary')) return Icons.badge_outlined;
    if (c.contains('stock') || c.contains('purchase')) return Icons.inventory_outlined;
    if (c.contains('transport')) return Icons.local_shipping_outlined;
    if (c.contains('food')) return Icons.restaurant_outlined;
    if (c.contains('mainten')) return Icons.build_outlined;
    if (c.contains('market')) return Icons.campaign_outlined;
    return Icons.receipt_outlined;
  }

  /// The owner manages shop settings (VAT, discounts, invoices), staff and
  /// the subscription.
  static const String ownerRole = 'Owner';
  static const String managerRole = 'Manager';

  static const List<String> employeeRoles = [ownerRole, managerRole, 'Pharmacist', 'Cashier', 'Salesperson', 'Staff'];
}
