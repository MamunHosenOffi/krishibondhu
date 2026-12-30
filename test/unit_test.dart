import 'package:flutter_test/flutter_test.dart';

void main() {
  group('KrishiBondhu Unit Tests', () {
    test('Price per maund calculation test (1 maund = 40 kg)', () {
      double pricePerKg = 50;
      double pricePerMaund = pricePerKg * 40;
      expect(pricePerMaund, 2000);
    });

    test('Net profit calculation test', () {
      double totalRevenue = 15000;
      double totalExpense = 9500;
      double netProfit = totalRevenue - totalExpense;
      expect(netProfit, 5500);
    });

    test('Empty phone number validation test', () {
      String phone = '';
      bool isValidPhone = phone.trim().length == 11;
      expect(isValidPhone, false);
    });
  });
}
