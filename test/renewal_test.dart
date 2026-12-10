import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_pos/features/common_models/subscription_models.dart';

void main() {
  final now = DateTime(2026, 11, 7, 10);

  test('days left on the current plan are kept: new days start after it ends', () {
    final sub = ShopSubscriptionModel(planId: 'monthly', expiresAt: DateTime(2026, 11, 17, 10));
    expect(sub.daysLeftAt(now), 10);
    expect(sub.renewalEndAt(30, now), DateTime(2026, 12, 17, 10));
  });

  test('the rest of a free trial is kept too', () {
    final trial = ShopSubscriptionModel(planId: SubscriptionPlanModel.freeTrialId, expiresAt: DateTime(2026, 11, 10, 10));
    expect(trial.renewalEndAt(365, now), DateTime(2027, 11, 10, 10));
  });

  test('an expired plan (or none) starts from now', () {
    final expired = ShopSubscriptionModel(planId: 'monthly', expiresAt: DateTime(2026, 11, 1));
    expect(expired.renewalEndAt(30, now), now.add(const Duration(days: 30)));
    expect(const ShopSubscriptionModel().renewalEndAt(30, now), now.add(const Duration(days: 30)));
  });
}
