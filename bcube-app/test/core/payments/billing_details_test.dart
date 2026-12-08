import 'package:app/core/payments/payment_sheet.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

void main() {
  test('the account becomes Stripe billing details, the country as ISO code', () {
    final billing = billingDetailsOf(testUser)!;
    expect(billing.email, testUser.email);
    expect(billing.name, 'Max Muster');
    expect(billing.address?.line1, 'Hauptstraße 1');
    expect(billing.address?.postalCode, '1100');
    expect(billing.address?.country, 'AT');
  });

  test('no address or an unknown country: none, Stripe asks itself', () {
    expect(billingDetailsOf(testUser.copyWith(street: null)), isNull);
    expect(billingDetailsOf(testUser.copyWith(country: 'Atlantis')), isNull);
    expect(billingDetailsOf(null), isNull);
  });
}
