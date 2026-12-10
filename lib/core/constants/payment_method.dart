import 'package:flutter/material.dart';

import 'app_strings.dart';

/// The *kind* of a payment. Stored in Firestore by [key] on sales
/// (`paymentMethod`, `tenders[].type`), due collections and expenses.
///
/// The shop's own named methods (bKash, Nagad, City Bank card…) live in
/// `tenants/{tid}/payment_methods` (`PaymentMethodModel`) and each has one
/// of these kinds. [credit] is never a method a shop picks — it marks a
/// sale where nothing was paid at checkout.
enum PaymentMethod {
  cash('cash', Icons.payments_outlined),
  card('card', Icons.credit_card_rounded),
  mobileBanking('mobile', Icons.phone_iphone_rounded),
  bank('bank', Icons.account_balance_outlined),
  other('other', Icons.wallet_outlined),
  credit('credit', Icons.schedule_rounded);

  const PaymentMethod(this.key, this.icon);

  final String key;
  final IconData icon;

  String get label => switch (this) {
    PaymentMethod.cash => AppStrings.paymentCash,
    PaymentMethod.card => AppStrings.paymentCard,
    PaymentMethod.mobileBanking => AppStrings.paymentMobile,
    PaymentMethod.bank => AppStrings.paymentBank,
    PaymentMethod.other => AppStrings.paymentOther,
    PaymentMethod.credit => AppStrings.paymentCredit,
  };

  /// Kinds a shop can give its own payment methods.
  static const List<PaymentMethod> selectable = [cash, card, mobileBanking, bank, other];

  static PaymentMethod fromKey(String? key) {
    for (final m in PaymentMethod.values) {
      if (m.key == key) return m;
    }
    return PaymentMethod.cash;
  }
}
