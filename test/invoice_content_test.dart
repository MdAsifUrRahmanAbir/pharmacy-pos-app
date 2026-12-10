import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_pos/core/services/invoice_text.dart';
import 'package:pharmacy_pos/features/common_models/sale_model.dart';
import 'package:pharmacy_pos/features/common_models/shop_settings_model.dart';
import 'package:pharmacy_pos/features/common_models/subscription_history_model.dart';
import 'package:pharmacy_pos/features/common_models/subscription_models.dart';

void main() {
  group('invoice content settings', () {
    test('shops saved before the setting existed show everything, no policy', () {
      final s = ShopSettingsModel.fromMap({'shopName': 'Rahim Store', 'address': 'Mirpur 10', 'phone': '017', 'email': 'a@b.c'});
      expect(s.invoiceShowLogo && s.invoiceShowAddress && s.invoiceShowPhone && s.invoiceShowEmail, isTrue);
      expect(s.invoiceAddress, 'Mirpur 10');
      expect(s.invoicePhone, '017');
      expect(s.invoiceEmail, 'a@b.c');
      expect(s.hasInvoicePolicy, isFalse);
    });

    test('hidden parts are blank on the invoice but kept in the profile', () {
      const s = ShopSettingsModel(
        address: 'Mirpur 10',
        phone: '017',
        email: 'a@b.c',
        logoBase64: 'aGVsbG8=',
        invoiceShowLogo: false,
        invoiceShowAddress: false,
        invoiceShowPhone: false,
        invoiceShowEmail: false,
      );
      expect(s.invoiceLogo, isNull);
      expect(s.logoBytes, isNotNull);
      expect([s.invoiceAddress, s.invoicePhone, s.invoiceEmail], ['', '', '']);
      expect(s.address, 'Mirpur 10');
    });

    test('settings survive a save / load round trip', () {
      const s = ShopSettingsModel(invoiceShowLogo: false, invoiceShowEmail: false, invoicePolicy: '  No cash refund.  ');
      final back = ShopSettingsModel.fromMap(s.toMap());
      expect(back.invoiceShowLogo, isFalse);
      expect(back.invoiceShowEmail, isFalse);
      expect(back.invoiceShowAddress, isTrue);
      expect(back.invoicePolicy, 'No cash refund.');
    });

    test('WhatsApp text follows the settings and prints the policy', () {
      final sale = SaleModel.fromMap({'id': 's1', 'invoiceNo': 'INV-1', 'items': <Map<String, dynamic>>[], 'total': 0});
      const shown = ShopSettingsModel(shopName: 'Rahim Store', address: 'Mirpur 10', invoicePolicy: 'Exchange within 7 days.');
      const hidden = ShopSettingsModel(shopName: 'Rahim Store', address: 'Mirpur 10', invoiceShowAddress: false);
      final a = InvoiceText.build(sale, shown);
      expect(a, contains('Mirpur 10'));
      expect(a, contains('Exchange within 7 days.'));
      expect(InvoiceText.build(sale, hidden), isNot(contains('Mirpur 10')));
    });
  });

  group('subscription history from the admin site', () {
    test('admin rows are labelled as admin with their days', () {
      final e = SubscriptionHistoryEntry.fromPlayEvent({
        'id': 'x',
        'source': 'admin',
        'status': 'extended',
        'planName': 'Monthly',
        'days': 15,
      });
      expect(e.source, HistorySource.admin);
      expect(e.status, HistoryStatus.extended);
      expect(e.days, 15);
    });

    test('rows without a source are still Google Play', () {
      final e = SubscriptionHistoryEntry.fromPlayEvent({'id': 'y', 'status': 'active'});
      expect(e.source, HistorySource.play);
      expect(e.status, HistoryStatus.active);
    });

    test('an approved payment shows the plan and dates actually activated', () {
      final e = SubscriptionHistoryEntry.fromPaymentRequest({
        'id': 'p',
        'status': 'approved',
        'planName': 'Monthly',
        'approvedPlanName': 'Yearly',
        'startedAt': DateTime(2026, 11, 17),
        'expiresAt': DateTime(2027, 11, 17),
      });
      expect(e.planName, 'Yearly');
      expect(e.expiresAt, DateTime(2027, 11, 17));
    });

    test('older payment requests without those fields still read', () {
      final e = SubscriptionHistoryEntry.fromPaymentRequest({'id': 'q', 'status': 'pending', 'planName': 'Monthly'});
      expect(e.planName, 'Monthly');
      expect(e.expiresAt, isNull);
      expect(ShopSubscriptionModel.fromMap(const {}).status, SubscriptionStatus.none);
    });
  });
}
