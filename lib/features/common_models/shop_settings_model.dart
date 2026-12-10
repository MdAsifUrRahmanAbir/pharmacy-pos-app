import 'dart:convert';
import 'dart:typed_data';

import '../../core/utils/map_parsers.dart';

/// How the Print button lays out an invoice. Shared invoices (WhatsApp,
/// email) are always A4.
enum InvoiceFormat {
  thermal('thermal'),
  a4('a4');

  final String key;
  const InvoiceFormat(this.key);

  static InvoiceFormat fromKey(String? key) =>
      InvoiceFormat.values.firstWhere((f) => f.key == key, orElse: () => InvoiceFormat.thermal);
}

class ShopSettingsModel {
  final String shopName;
  final String ownerName;
  final String phone;
  final String email;
  final String address;
  final String businessType;
  final String currencySymbol;
  final String invoiceFooter;

  /// Compressed shop logo (base64, ~20–60 KB) — printed on invoices.
  final String logoBase64;

  // ---- Invoice / printing ----
  final InvoiceFormat invoiceFormat;
  final int thermalWidthMm; // 58 or 80

  // ---- What the invoice shows (owner's choice; all on by default) ----
  final bool invoiceShowLogo;
  final bool invoiceShowAddress;
  final bool invoiceShowPhone;
  final bool invoiceShowEmail;

  /// Return / exchange / warranty terms printed above the footer. Empty =
  /// no policy section.
  final String invoicePolicy;

  static const int maxPolicyLength = 600;

  // ---- Sales rules (owner only) ----
  final bool allowDiscount;
  final bool vatEnabled;
  final double vatRate; // percent, applied after discount
  final String vatRegNo; // BIN / VAT registration, printed when set

  // ---- Pharmacy ----
  final String drugLicenseNo; // printed on invoices when set
  final String pharmacistName; // registered pharmacist, printed when set

  const ShopSettingsModel({
    this.shopName = '',
    this.ownerName = '',
    this.phone = '',
    this.email = '',
    this.address = '',
    this.businessType = 'Retail pharmacy',
    this.currencySymbol = '৳',
    this.invoiceFooter = 'Get well soon! Thank you.',
    this.logoBase64 = '',
    this.invoiceFormat = InvoiceFormat.thermal,
    this.thermalWidthMm = 80,
    this.invoiceShowLogo = true,
    this.invoiceShowAddress = true,
    this.invoiceShowPhone = true,
    this.invoiceShowEmail = true,
    this.invoicePolicy = '',
    this.allowDiscount = true,
    this.vatEnabled = false,
    this.vatRate = 5,
    this.vatRegNo = '',
    this.drugLicenseNo = '',
    this.pharmacistName = '',
  });

  bool get isConfigured => shopName.trim().isNotEmpty;
  bool get hasLogo => logoBase64.isNotEmpty;

  /// VAT percent to charge on new sales (0 when VAT is off).
  double get activeVatRate => vatEnabled ? vatRate : 0;

  // ---- What actually goes on an invoice (screen, print, PDF, text) ----

  /// The logo, unless the owner hid it on invoices.
  Uint8List? get invoiceLogo => invoiceShowLogo ? logoBytes : null;
  String get invoiceAddress => invoiceShowAddress ? address.trim() : '';
  String get invoicePhone => invoiceShowPhone ? phone.trim() : '';
  String get invoiceEmail => invoiceShowEmail ? email.trim() : '';
  bool get hasInvoicePolicy => invoicePolicy.trim().isNotEmpty;

  /// Decoded once per logo: the same bytes on every rebuild, so the
  /// image doesn't reload (flicker) whenever the settings stream ticks.
  Uint8List? get logoBytes {
    if (logoBase64.isEmpty) return null;
    if (identical(logoBase64, _logoSource) || logoBase64 == _logoSource) return _logoCache;
    Uint8List? bytes;
    try {
      bytes = base64Decode(logoBase64);
    } catch (_) {
      bytes = null;
    }
    _logoSource = logoBase64;
    _logoCache = bytes;
    return bytes;
  }

  static String? _logoSource;
  static Uint8List? _logoCache;

  factory ShopSettingsModel.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const ShopSettingsModel();
    const d = ShopSettingsModel();
    final symbol = parseString(map['currencySymbol']).trim();
    final width = parseInt(map['thermalWidthMm'], fallback: d.thermalWidthMm);
    return ShopSettingsModel(
      shopName: parseString(map['shopName']),
      ownerName: parseString(map['ownerName']),
      phone: parseString(map['phone']),
      email: parseString(map['email']),
      address: parseString(map['address']),
      businessType: parseString(map['businessType'], fallback: d.businessType),
      currencySymbol: symbol.isEmpty ? d.currencySymbol : symbol,
      invoiceFooter: parseString(map['invoiceFooter'], fallback: d.invoiceFooter),
      logoBase64: parseString(map['logoBase64']),
      invoiceFormat: InvoiceFormat.fromKey(map['invoiceFormat'] as String?),
      thermalWidthMm: width == 58 ? 58 : 80,
      invoiceShowLogo: parseBool(map['invoiceShowLogo'], fallback: true),
      invoiceShowAddress: parseBool(map['invoiceShowAddress'], fallback: true),
      invoiceShowPhone: parseBool(map['invoiceShowPhone'], fallback: true),
      invoiceShowEmail: parseBool(map['invoiceShowEmail'], fallback: true),
      invoicePolicy: parseString(map['invoicePolicy']),
      allowDiscount: parseBool(map['allowDiscount'], fallback: d.allowDiscount),
      vatEnabled: parseBool(map['vatEnabled'], fallback: d.vatEnabled),
      vatRate: parseDouble(map['vatRate'], fallback: d.vatRate),
      vatRegNo: parseString(map['vatRegNo']),
      drugLicenseNo: parseString(map['drugLicenseNo']),
      pharmacistName: parseString(map['pharmacistName']),
    );
  }

  Map<String, dynamic> toMap() => {
        'shopName': shopName.trim(),
        'ownerName': ownerName.trim(),
        'phone': phone.trim(),
        'email': email.trim(),
        'address': address.trim(),
        'businessType': businessType,
        'currencySymbol': currencySymbol.trim(),
        'invoiceFooter': invoiceFooter.trim(),
        'logoBase64': logoBase64,
        'invoiceFormat': invoiceFormat.key,
        'thermalWidthMm': thermalWidthMm,
        'invoiceShowLogo': invoiceShowLogo,
        'invoiceShowAddress': invoiceShowAddress,
        'invoiceShowPhone': invoiceShowPhone,
        'invoiceShowEmail': invoiceShowEmail,
        'invoicePolicy': invoicePolicy.trim(),
        'allowDiscount': allowDiscount,
        'vatEnabled': vatEnabled,
        'vatRate': vatRate,
        'vatRegNo': vatRegNo.trim(),
        'drugLicenseNo': drugLicenseNo.trim(),
        'pharmacistName': pharmacistName.trim(),
      };
}
