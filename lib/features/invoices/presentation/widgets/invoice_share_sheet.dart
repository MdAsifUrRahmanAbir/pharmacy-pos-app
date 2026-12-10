import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/services/invoice_text.dart';
import '../../../../core/services/pdf_service.dart';
import '../../../../core/utils/error_mapper.dart';
import '../../../../core/utils/external_launcher.dart';
import '../../../../core/widgets/common/menu_tile.dart';
import '../../../../core/widgets/utility/custom_bottom_sheet.dart';
import '../../../../core/widgets/utility/custom_snackbar.dart';
import '../../../common_models/customer_model.dart';
import '../../../common_models/sale_model.dart';
import '../../../common_models/shop_settings_model.dart';
import '../../../customers/data/repositories/customers_repository.dart';
import '../../../shop_settings/data/repositories/shop_settings_repository.dart';

/// Print / send actions for one invoice, shared by the sale-success
/// screen and the invoice detail screen.
class InvoiceActions {
  InvoiceActions._();

  static ShopSettingsModel _shop(WidgetRef ref) =>
      ref.read(shopSettingsProvider).value ?? const ShopSettingsModel();

  /// Latest contact details: the saved customer (they may have added an
  /// email since the sale), falling back to what the invoice recorded.
  static ({String phone, String email}) contactOf(WidgetRef ref, SaleModel sale) {
    CustomerModel? customer;
    if (sale.hasCustomer) {
      for (final c in ref.read(customersStreamProvider).value ?? const <CustomerModel>[]) {
        if (c.id == sale.customerId) {
          customer = c;
          break;
        }
      }
    }
    final phone = (customer?.phone.isNotEmpty ?? false) ? customer!.phone : sale.customerPhone;
    final email = (customer?.email.isNotEmpty ?? false) ? customer!.email : sale.customerEmail;
    return (phone: phone, email: email);
  }

  static String formatLabel(ShopSettingsModel shop, InvoiceFormat format) => switch (format) {
        InvoiceFormat.thermal => '${AppStrings.thermalReceipt} ${shop.thermalWidthMm} mm',
        InvoiceFormat.a4 => AppStrings.a4Invoice,
      };

  static Future<void> print(BuildContext context, WidgetRef ref, SaleModel sale, {InvoiceFormat? format}) async {
    try {
      final bytes = await PdfService.buildInvoice(sale, _shop(ref), format: format);
      await PdfService.printPdf(bytes, sale.invoiceNo);
    } catch (e) {
      if (context.mounted) CustomSnackBar.error(context, getErrorMessage(e));
    }
  }

  /// A4 PDF through the system share sheet (WhatsApp, Gmail, Drive…).
  static Future<void> sharePdf(BuildContext context, WidgetRef ref, SaleModel sale, {List<String>? emails}) async {
    try {
      final shop = _shop(ref);
      final bytes = await PdfService.buildA4(sale, shop);
      await PdfService.sharePdf(
        bytes,
        '${sale.invoiceNo}.pdf',
        subject: InvoiceText.emailSubject(sale, shop),
        body: InvoiceText.build(sale, shop, forWhatsApp: false),
        emails: emails,
      );
    } catch (e) {
      if (context.mounted) CustomSnackBar.error(context, getErrorMessage(e));
    }
  }

  /// Opens the customer's WhatsApp chat with the invoice typed in.
  static Future<void> whatsApp(BuildContext context, WidgetRef ref, SaleModel sale) async {
    final contact = contactOf(ref, sale);
    final ok = await ExternalLauncher.whatsApp(phone: contact.phone, text: InvoiceText.build(sale, _shop(ref)));
    if (!ok && context.mounted) CustomSnackBar.error(context, AppStrings.errNoWhatsApp);
  }

  /// Email with the A4 PDF attached and the customer's address filled in.
  static Future<void> email(BuildContext context, WidgetRef ref, SaleModel sale) async {
    final contact = contactOf(ref, sale);
    await sharePdf(context, ref, sale, emails: contact.email.isEmpty ? null : [contact.email]);
  }

  /// The actions run with the calling screen's [context] and [ref], so
  /// they keep working after the sheet closes.
  static Future<void> showSheet(BuildContext context, WidgetRef ref, SaleModel sale) {
    final shop = _shop(ref);
    final contact = contactOf(ref, sale);
    final other = shop.invoiceFormat == InvoiceFormat.thermal ? InvoiceFormat.a4 : InvoiceFormat.thermal;
    return CustomBottomSheet.show<void>(
      context,
      title: AppStrings.sendOrPrint,
      child: _InvoiceShareSheet(
        options: [
          (
            Icons.chat_rounded,
            AppStrings.sendOnWhatsApp,
            contact.phone.isEmpty ? AppStrings.chooseChat : contact.phone,
            AppColors.success,
            () => whatsApp(context, ref, sale),
          ),
          (
            Icons.email_outlined,
            AppStrings.sendByEmail,
            contact.email.isEmpty ? AppStrings.pdfAttachedNoEmail : '${contact.email} · ${AppStrings.pdfAttached}',
            AppColors.primaryDark,
            () => email(context, ref, sale),
          ),
          (
            Icons.picture_as_pdf_outlined,
            AppStrings.sharePdf,
            AppStrings.sharePdfHint,
            AppColors.error,
            () => sharePdf(context, ref, sale),
          ),
          (
            Icons.print_outlined,
            AppStrings.print,
            formatLabel(shop, shop.invoiceFormat),
            AppColors.primary,
            () => print(context, ref, sale),
          ),
          (
            other == InvoiceFormat.a4 ? Icons.description_outlined : Icons.receipt_outlined,
            '${AppStrings.printAs} ${formatLabel(shop, other)}',
            AppStrings.printOtherHint,
            AppColors.textSecondary,
            () => print(context, ref, sale, format: other),
          ),
        ],
      ),
    );
  }
}

typedef _ShareOption = (IconData icon, String title, String subtitle, Color color, Future<void> Function() action);

class _InvoiceShareSheet extends StatelessWidget {
  final List<_ShareOption> options;

  const _InvoiceShareSheet({required this.options});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (icon, title, subtitle, color, action) in options)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSizes.sm),
            child: MenuTile(
              icon: icon,
              title: title,
              subtitle: subtitle,
              iconColor: color,
              onTap: () {
                Navigator.of(context).pop();
                action();
              },
            ),
          ),
      ],
    );
  }
}
