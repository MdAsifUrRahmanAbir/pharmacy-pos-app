import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_pos/features/common_models/shop_settings_model.dart';
import 'package:pharmacy_pos/features/common_models/tenant_model.dart';
import 'package:pharmacy_pos/features/shop_settings/data/repositories/shop_settings_repository.dart';

void main() {
  const settings = ShopSettingsModel(
    shopName: 'Rahim Store',
    ownerName: 'Rahim',
    address: 'Dhaka',
    businessType: 'Small pharmacy',
    phone: '01700-000000',
    email: 'shop@x.com',
  );

  test('only the name, owner, address and type go to the shop doc', () {
    expect(ShopSettingsRepository.profileFields(settings).keys.toSet(),
        {'shopName', 'ownerName', 'address', 'businessType'});
  });

  test('changes = fields that differ (phone / email never overwrite)', () {
    const tenant = TenantModel(
      id: 't',
      shopName: 'Old name',
      ownerName: 'Rahim',
      address: 'Dhaka',
      businessType: 'Grocery / mini shop',
      phone: '+8801711000001',
      email: 'owner@x.com',
    );
    expect(ShopSettingsRepository.profileChanges(settings, tenant), {
      'shopName': 'Rahim Store',
      'businessType': 'Small pharmacy',
    });
  });

  test('no changes when in step, and empty settings never clear the shop doc', () {
    const inStep = TenantModel(
      id: 't',
      shopName: 'Rahim Store',
      ownerName: 'Rahim',
      address: 'Dhaka',
      businessType: 'Small pharmacy',
    );
    expect(ShopSettingsRepository.profileChanges(settings, inStep), isEmpty);
    const blank = ShopSettingsModel(shopName: 'Rahim Store', ownerName: '', address: '', businessType: 'Small pharmacy');
    expect(ShopSettingsRepository.profileChanges(blank, inStep), isEmpty);
  });
}
