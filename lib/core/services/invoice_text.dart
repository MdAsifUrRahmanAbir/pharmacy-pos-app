import '../../features/common_models/sale_model.dart';
import '../../features/common_models/shop_settings_model.dart';
import '../constants/app_info.dart';
import '../constants/app_strings.dart';
import '../utils/currency_formatter.dart';
import '../utils/date_formatter.dart';

/// Plain-text invoice for WhatsApp and email messages. WhatsApp renders
/// `*bold*`; mail apps show the asterisks, so [forWhatsApp] toggles them.
class InvoiceText {
  InvoiceText._();

  static String build(SaleModel sale, ShopSettingsModel shop, {bool forWhatsApp = true}) {
    String b(String s) => forWhatsApp ? '*$s*' : s;
    String m(num v) => CurrencyFormatter.format(v);
    final shopName = shop.shopName.isEmpty ? AppInfo.appName : shop.shopName;
    final lines = <String>[
      b(shopName),
      if (shop.invoiceAddress.isNotEmpty) shop.invoiceAddress,
      if (shop.invoicePhone.isNotEmpty) '${AppStrings.phone}: ${shop.invoicePhone}',
      if (shop.invoiceEmail.isNotEmpty) '${AppStrings.email}: ${shop.invoiceEmail}',
      '',
      '${b(AppStrings.invoice)}: ${sale.invoiceNo}',
      '${AppStrings.date}: ${DateFormatter.dateTime(sale.createdAt)}',
      '${AppStrings.customer}: ${sale.customerName.isEmpty ? AppStrings.walkInCustomer : sale.customerName}',
      '------------------------------',
      for (final item in sale.items) ...[
        item.name,
        '  ${CurrencyFormatter.qty(item.qty)} ${item.unit} x ${m(item.price)} = ${m(item.total)}',
        if (item.expiryDates.isNotEmpty)
          '  ${AppStrings.expires}: ${{for (final d in item.expiryDates) DateFormatter.shortDate(d)}.join(', ')}',
      ],
      '------------------------------',
      '${AppStrings.subtotal}: ${m(sale.subtotal)}',
      if (sale.discount > 0) '${AppStrings.discount}: -${m(sale.discount)}',
      if (sale.hasVat) '${AppStrings.vat} (${CurrencyFormatter.qty(sale.vatRate)}%): ${m(sale.vat)}',
      b('${AppStrings.total}: ${m(sale.total)}'),
      for (final t in sale.paymentLines) '${AppStrings.paid} (${t.name}): ${m(t.amount)}',
      if (sale.change > 0) '${AppStrings.change}: ${m(sale.change)}',
      if (sale.hasDue) b('${AppStrings.due}: ${m(sale.due)}'),
      if (shop.hasInvoicePolicy) ...['', b(AppStrings.invoicePolicyTitle), shop.invoicePolicy.trim()],
      if (shop.invoiceFooter.isNotEmpty) ...['', shop.invoiceFooter],
      '',
      '— ${AppInfo.appName} · ${AppInfo.website}',
    ];
    return lines.join('\n');
  }

  static String emailSubject(SaleModel sale, ShopSettingsModel shop) {
    final shopName = shop.shopName.isEmpty ? AppInfo.appName : shop.shopName;
    return '${AppStrings.invoice} ${sale.invoiceNo} · $shopName';
  }
}
