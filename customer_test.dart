import 'package:flutter_test/flutter_test.dart';
import 'package:data_bisa/models/customer.dart';

void main() {
  group('Customer remaining tenor estimate', () {
    Customer makeCustomer(DateTime submitted, int tenor) => Customer(
          name: 'Test',
          phone: '08123456789',
          contractNumber: 'CTR-001',
          submissionDate: submitted,
          limitAmount: 1000000,
          promo: '-',
          tenorMonths: tenor,
          vas: const [],
          device: 'Phone',
          createdAt: submitted,
        );

    test('full tenor remains on submission date', () {
      final customer = makeCustomer(DateTime(2026, 1, 10), 12);
      expect(customer.remainingMonthsAt(DateTime(2026, 1, 10)), 12);
    });

    test('counts only completed months', () {
      final customer = makeCustomer(DateTime(2026, 1, 10), 12);
      expect(customer.remainingMonthsAt(DateTime(2026, 3, 9)), 11);
      expect(customer.remainingMonthsAt(DateTime(2026, 3, 10)), 10);
    });

    test('remaining months never goes below zero', () {
      final customer = makeCustomer(DateTime(2024, 1, 10), 12);
      expect(customer.remainingMonthsAt(DateTime(2026, 1, 10)), 0);
    });
  });
}
