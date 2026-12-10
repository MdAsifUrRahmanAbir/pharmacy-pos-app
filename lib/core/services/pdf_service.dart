import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../features/common_models/report_summary.dart';
import '../../features/common_models/sale_model.dart';
import '../../features/common_models/shop_settings_model.dart';
import '../constants/app_info.dart';
import '../constants/app_strings.dart';
import '../utils/currency_formatter.dart';
import '../utils/date_formatter.dart';

/// Builds invoice / report PDFs and hands them to the system print or
/// share sheet. Uses the built-in PDF font, so the currency symbol falls
/// back to "Tk" when it isn't Latin (see [CurrencyFormatter.pdfSymbol]).
///
/// Invoices come in two layouts, picked in Shop settings:
///  * thermal — 58 / 80 mm receipt roll for POS printers
///  * A4 — full-page invoice for office printers; also what gets shared
///    on WhatsApp / email.
class PdfService {
  PdfService._();

  static String _m(num v) => CurrencyFormatter.format(v, symbol: CurrencyFormatter.pdfSymbol());

  static const PdfColor _brand = PdfColor.fromInt(0xFF0E9F8A);
  static const PdfColor _muted = PdfColors.grey700;

  /// Small developer credit printed at the very bottom of every invoice.
  static const String _devLine1 = '${AppInfo.appName} by ${AppInfo.developer}';
  static const String _devLine2 =
      '${AppStrings.getThisPos}: WhatsApp ${AppInfo.salesWhatsApp} · ${AppInfo.website} · ${AppInfo.facebookShort}';

  static String _shopName(ShopSettingsModel shop) => shop.shopName.isEmpty ? AppInfo.appName : shop.shopName;

  static String _customer(SaleModel sale) => sale.customerName.isEmpty ? AppStrings.walkInCustomer : sale.customerName;

  static String _vatLabel(SaleModel sale) =>
      '${AppStrings.vat} (${CurrencyFormatter.qty(sale.vatRate)}%)';

  static String? _expiryLine(SaleItem item) {
    final dates = item.expiryDates;
    if (dates.isEmpty) return null;
    final unique = <String>{for (final d in dates) DateFormatter.shortDate(d)};
    return '${AppStrings.expires}: ${unique.join(', ')}';
  }

  static pw.ImageProvider? _logo(ShopSettingsModel shop) {
    final bytes = shop.invoiceLogo;
    if (bytes == null) return null;
    try {
      return pw.MemoryImage(bytes);
    } catch (_) {
      return null;
    }
  }

  /// The invoice in the shop's chosen print layout (or [format]).
  static Future<Uint8List> buildInvoice(SaleModel sale, ShopSettingsModel shop, {InvoiceFormat? format}) {
    return switch (format ?? shop.invoiceFormat) {
      InvoiceFormat.thermal => buildThermal(sale, shop),
      InvoiceFormat.a4 => buildA4(sale, shop),
    };
  }

  // ---------------------------------------------------------------------
  // Thermal receipt (58 / 80 mm roll)
  // ---------------------------------------------------------------------

  static Future<Uint8List> buildThermal(SaleModel sale, ShopSettingsModel shop) async {
    final narrow = shop.thermalWidthMm == 58;
    final doc = pw.Document(title: sale.invoiceNo, author: _shopName(shop));
    final base = narrow ? 7.0 : 8.0;
    final small = pw.TextStyle(fontSize: base);
    final bold = pw.TextStyle(fontSize: base, fontWeight: pw.FontWeight.bold);
    final tiny = pw.TextStyle(fontSize: base - 2, color: _muted);
    final logo = _logo(shop);

    pw.Widget row(String l, String r, {pw.TextStyle? style}) => pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 1),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(child: pw.Text(l, style: style ?? small)),
              pw.SizedBox(width: 4),
              pw.Text(r, style: style ?? small),
            ],
          ),
        );

    pw.Widget divider() => pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 3),
          child: pw.Divider(thickness: 0.5, borderStyle: pw.BorderStyle.dashed, height: 1),
        );

    final format = narrow ? PdfPageFormat.roll57 : PdfPageFormat.roll80;

    doc.addPage(
      pw.Page(
        pageFormat: format.copyWith(marginLeft: 8, marginRight: 8, marginTop: 10, marginBottom: 10),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            if (logo != null) pw.Center(child: pw.Image(logo, height: narrow ? 34 : 44, fit: pw.BoxFit.contain)),
            if (logo != null) pw.SizedBox(height: 3),
            pw.Text(
              _shopName(shop),
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(fontSize: base + 5, fontWeight: pw.FontWeight.bold),
            ),
            if (shop.invoiceAddress.isNotEmpty)
              pw.Text(shop.invoiceAddress, textAlign: pw.TextAlign.center, style: small),
            if (shop.invoicePhone.isNotEmpty)
              pw.Text('${AppStrings.phone}: ${shop.invoicePhone}', textAlign: pw.TextAlign.center, style: small),
            if (shop.invoiceEmail.isNotEmpty)
              pw.Text('${AppStrings.email}: ${shop.invoiceEmail}', textAlign: pw.TextAlign.center, style: small),
            if (shop.vatRegNo.isNotEmpty)
              pw.Text('${AppStrings.vatRegNo}: ${shop.vatRegNo}', textAlign: pw.TextAlign.center, style: small),
            if (shop.drugLicenseNo.trim().isNotEmpty)
              pw.Text('${AppStrings.drugLicenseShort}: ${shop.drugLicenseNo.trim()}',
                  textAlign: pw.TextAlign.center, style: small),
            divider(),
            row(AppStrings.invoice, sale.invoiceNo, style: bold),
            row(AppStrings.date, DateFormatter.dateTime(sale.createdAt)),
            row(AppStrings.customer, _customer(sale)),
            if (sale.customerPhone.isNotEmpty) row(AppStrings.phone, sale.customerPhone),
            if (sale.employeeName.isNotEmpty) row(AppStrings.servedBy, sale.employeeName),
            divider(),
            for (final item in sale.items)
              pw.Padding(
                padding: const pw.EdgeInsets.symmetric(vertical: 2),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(item.name, style: bold),
                    if (_expiryLine(item) != null) pw.Text(_expiryLine(item)!, style: tiny),
                    row('${CurrencyFormatter.qty(item.qty)} ${item.unit} x ${_m(item.price)}', _m(item.total)),
                  ],
                ),
              ),
            divider(),
            row(AppStrings.subtotal, _m(sale.subtotal)),
            if (sale.discount > 0) row(AppStrings.discount, '-${_m(sale.discount)}'),
            if (sale.hasVat) row(_vatLabel(sale), _m(sale.vat)),
            row(AppStrings.total, _m(sale.total), style: pw.TextStyle(fontSize: base + 2, fontWeight: pw.FontWeight.bold)),
            for (final t in sale.paymentLines) row('${AppStrings.paid} (${t.name})', _m(t.amount)),
            if (sale.change > 0) row(AppStrings.change, _m(sale.change)),
            if (sale.hasDue) row(AppStrings.due, _m(sale.due), style: bold),
            if (sale.note.isNotEmpty) ...[
              pw.SizedBox(height: 3),
              pw.Text('${AppStrings.note}: ${sale.note}', style: small),
            ],
            divider(),
            if (shop.hasInvoicePolicy) ...[
              pw.Text(AppStrings.invoicePolicyTitle, style: bold),
              pw.Text(shop.invoicePolicy.trim(), style: tiny.copyWith(color: PdfColors.black)),
              divider(),
            ],
            if (shop.invoiceFooter.isNotEmpty)
              pw.Text(shop.invoiceFooter, textAlign: pw.TextAlign.center, style: small),
            pw.SizedBox(height: 6),
            pw.Text(_devLine1, textAlign: pw.TextAlign.center, style: tiny),
            pw.Text(_devLine2, textAlign: pw.TextAlign.center, style: tiny),
          ],
        ),
      ),
    );
    return doc.save();
  }

  // ---------------------------------------------------------------------
  // A4 invoice (office printer, WhatsApp / email)
  // ---------------------------------------------------------------------

  static Future<Uint8List> buildA4(SaleModel sale, ShopSettingsModel shop) async {
    final doc = pw.Document(title: sale.invoiceNo, author: _shopName(shop));
    final logo = _logo(shop);
    const label = pw.TextStyle(fontSize: 9, color: _muted);
    const body = pw.TextStyle(fontSize: 10);
    final strong = const pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold);

    pw.Widget totalRow(String l, String r, {bool emphasize = false, PdfColor? color}) => pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 2.5),
          child: pw.Row(
            children: [
              pw.Expanded(child: pw.Text(l, style: emphasize ? strong : body)),
              pw.Text(
                r,
                style: (emphasize ? const pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold) : body)
                    .copyWith(color: color),
              ),
            ],
          ),
        );

    final status = sale.hasDue ? AppStrings.statusDue : AppStrings.statusPaid;
    final statusColor = sale.hasDue ? PdfColors.orange700 : PdfColors.green700;

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(36, 36, 36, 28),
        footer: (context) => pw.Column(
          children: [
            pw.Divider(color: PdfColors.grey300, thickness: 0.5),
            pw.Row(
              children: [
                pw.Expanded(
                  child: pw.Text('$_devLine1  ·  $_devLine2',
                      style: const pw.TextStyle(fontSize: 6.5, color: PdfColors.grey600)),
                ),
                pw.Text('${context.pageNumber}/${context.pagesCount}',
                    style: const pw.TextStyle(fontSize: 6.5, color: PdfColors.grey600)),
              ],
            ),
          ],
        ),
        build: (context) => [
          // ---- Header: shop on the left, invoice meta on the right ----
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              if (logo != null) ...[
                pw.Container(
                  width: 64,
                  height: 64,
                  child: pw.Image(logo, fit: pw.BoxFit.contain),
                ),
                pw.SizedBox(width: 12),
              ],
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(_shopName(shop), style: const pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
                    if (shop.invoiceAddress.isNotEmpty) pw.Text(shop.invoiceAddress, style: body),
                    if (shop.invoicePhone.isNotEmpty) pw.Text('${AppStrings.phone}: ${shop.invoicePhone}', style: body),
                    if (shop.invoiceEmail.isNotEmpty) pw.Text('${AppStrings.email}: ${shop.invoiceEmail}', style: body),
                    if (shop.vatRegNo.isNotEmpty) pw.Text('${AppStrings.vatRegNo}: ${shop.vatRegNo}', style: body),
                    if (shop.drugLicenseNo.trim().isNotEmpty)
                      pw.Text('${AppStrings.drugLicenseShort}: ${shop.drugLicenseNo.trim()}', style: body),
                    if (shop.pharmacistName.trim().isNotEmpty)
                      pw.Text('${AppStrings.pharmacist}: ${shop.pharmacistName.trim()}',
                          style: body),
                  ],
                ),
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    AppStrings.invoiceTitle,
                    style: const pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold, color: _brand, letterSpacing: 1.5),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(sale.invoiceNo, style: strong),
                  pw.Text(DateFormatter.dateTime(sale.createdAt), style: body),
                  pw.SizedBox(height: 6),
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(color: statusColor),
                      borderRadius: pw.BorderRadius.circular(10),
                    ),
                    child: pw.Text(status, style: pw.TextStyle(fontSize: 9, color: statusColor, fontWeight: pw.FontWeight.bold)),
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 18),

          // ---- Bill to / served by ----
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(color: PdfColors.grey100, borderRadius: pw.BorderRadius.circular(6)),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(AppStrings.billTo, style: label),
                      pw.SizedBox(height: 2),
                      pw.Text(_customer(sale), style: strong),
                      if (sale.customerPhone.isNotEmpty) pw.Text(sale.customerPhone, style: body),
                      if (sale.customerEmail.isNotEmpty) pw.Text(sale.customerEmail, style: body),
                    ],
                  ),
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(AppStrings.payment, style: label),
                    pw.SizedBox(height: 2),
                    pw.Text(sale.paymentLabel, style: strong),
                    if (sale.employeeName.isNotEmpty) ...[
                      pw.SizedBox(height: 4),
                      pw.Text('${AppStrings.servedBy}: ${sale.employeeName}', style: body),
                    ],
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 14),

          // ---- Items ----
          pw.TableHelper.fromTextArray(
            headers: ['#', AppStrings.item, AppStrings.qty, AppStrings.unitPrice, AppStrings.amount],
            data: [
              for (var i = 0; i < sale.items.length; i++)
                [
                  '${i + 1}',
                  [sale.items[i].name, ?_expiryLine(sale.items[i])].join('\n'),
                  '${CurrencyFormatter.qty(sale.items[i].qty)} ${sale.items[i].unit}',
                  _m(sale.items[i].price),
                  _m(sale.items[i].total),
                ],
            ],
            border: null,
            headerStyle: const pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold, color: PdfColors.white),
            headerDecoration: const pw.BoxDecoration(color: _brand),
            cellStyle: body,
            cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            rowDecoration: const pw.BoxDecoration(
              border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.5)),
            ),
            columnWidths: {
              0: const pw.FixedColumnWidth(24),
              1: const pw.FlexColumnWidth(4),
              2: const pw.FlexColumnWidth(1.4),
              3: const pw.FlexColumnWidth(1.6),
              4: const pw.FlexColumnWidth(1.8),
            },
            cellAlignments: {
              0: pw.Alignment.centerLeft,
              1: pw.Alignment.centerLeft,
              2: pw.Alignment.centerRight,
              3: pw.Alignment.centerRight,
              4: pw.Alignment.centerRight,
            },
            headerAlignments: {
              2: pw.Alignment.centerRight,
              3: pw.Alignment.centerRight,
              4: pw.Alignment.centerRight,
            },
          ),
          pw.SizedBox(height: 12),

          // ---- Totals ----
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: sale.note.isEmpty
                    ? pw.SizedBox()
                    : pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(AppStrings.note, style: label),
                          pw.Text(sale.note, style: body),
                        ],
                      ),
              ),
              pw.SizedBox(width: 24),
              pw.SizedBox(
                width: 220,
                child: pw.Column(
                  children: [
                    totalRow(AppStrings.subtotal, _m(sale.subtotal)),
                    if (sale.discount > 0) totalRow(AppStrings.discount, '-${_m(sale.discount)}'),
                    if (sale.hasVat) totalRow(_vatLabel(sale), _m(sale.vat)),
                    pw.Divider(color: PdfColors.grey400, thickness: 0.7),
                    totalRow(AppStrings.total, _m(sale.total), emphasize: true),
                    for (final t in sale.paymentLines) totalRow('${AppStrings.paid} (${t.name})', _m(t.amount)),
                    if (sale.change > 0) totalRow(AppStrings.change, _m(sale.change)),
                    if (sale.hasDue) totalRow(AppStrings.due, _m(sale.due), emphasize: true, color: PdfColors.orange800),
                  ],
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 28),
          if (shop.hasInvoicePolicy) ...[
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey300, width: 0.7),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(AppStrings.invoicePolicyTitle, style: label),
                  pw.SizedBox(height: 3),
                  pw.Text(shop.invoicePolicy.trim(), style: const pw.TextStyle(fontSize: 9)),
                ],
              ),
            ),
            pw.SizedBox(height: 16),
          ],
          if (shop.invoiceFooter.isNotEmpty)
            pw.Center(child: pw.Text(shop.invoiceFooter, style: const pw.TextStyle(fontSize: 10, color: _muted))),
        ],
      ),
    );
    return doc.save();
  }

  // ---------------------------------------------------------------------
  // Sales report (A4)
  // ---------------------------------------------------------------------

  static Future<Uint8List> buildReport(ReportSummary r, ShopSettingsModel shop, String rangeLabel) async {
    final doc = pw.Document(title: AppStrings.salesReport);
    final h = const pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold);

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        footer: (context) => pw.Text(
          '$_devLine1  ·  $_devLine2',
          style: const pw.TextStyle(fontSize: 6.5, color: PdfColors.grey600),
        ),
        build: (context) => [
          pw.Text(_shopName(shop), style: const pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
          pw.Text('${AppStrings.salesReport} - $rangeLabel'),
          pw.Text(
            '${DateFormatter.shortDate(r.start)} - '
            '${DateFormatter.shortDate(r.end.subtract(const Duration(days: 1)))}',
            style: const pw.TextStyle(color: PdfColors.grey700),
          ),
          pw.SizedBox(height: 16),
          pw.Text(AppStrings.summary, style: h),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: [AppStrings.metric, AppStrings.value],
            data: [
              [AppStrings.totalSales, _m(r.totalSales)],
              [AppStrings.orders, '${r.orders}'],
              [AppStrings.avgOrder, _m(r.avgOrder)],
              [AppStrings.itemsSold, CurrencyFormatter.qty(r.itemsSold)],
              [AppStrings.discounts, _m(r.discounts)],
              if (r.vat > 0) [AppStrings.vatCollected, _m(r.vat)],
              [AppStrings.grossProfit, _m(r.grossProfit)],
              [AppStrings.expenses, _m(r.expenses)],
              if (r.stockLoss > 0) [AppStrings.stockLoss, _m(r.stockLoss)],
              [AppStrings.netProfit, _m(r.netProfit)],
              [AppStrings.collected, _m(r.collected)],
              [AppStrings.dueOutstanding, _m(r.dueOutstanding)],
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Text(AppStrings.paymentMethods, style: h),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: [AppStrings.method, AppStrings.amount],
            data: [for (final e in r.byPayment.entries) [e.key, _m(e.value)]],
          ),
          pw.SizedBox(height: 16),
          pw.Text(AppStrings.topProducts, style: h),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: [AppStrings.product, AppStrings.qty, AppStrings.revenue],
            data: [
              for (final p in r.topProducts) [p.name, CurrencyFormatter.qty(p.qty), _m(p.revenue)],
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Text(AppStrings.dailySales, style: h),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: [AppStrings.date, AppStrings.sales],
            data: [for (final d in r.daily) [DateFormatter.shortDate(d.day), _m(d.sales)]],
          ),
        ],
      ),
    );
    return doc.save();
  }

  // ---------------------------------------------------------------------
  // Output
  // ---------------------------------------------------------------------

  static Future<void> printPdf(Uint8List bytes, String name) {
    return Printing.layoutPdf(onLayout: (_) async => bytes, name: name);
  }

  static Future<void> sharePdf(Uint8List bytes, String fileName, {String? subject, String? body, List<String>? emails}) {
    return Printing.sharePdf(bytes: bytes, filename: fileName, subject: subject, body: body, emails: emails);
  }
}
