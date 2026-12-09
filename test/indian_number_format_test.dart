import 'package:flutter_test/flutter_test.dart';
import 'package:multiproviewer/utils/indian_number_format.dart';

void main() {
  test('formatIndianAmount groups as last 3 digits then pairs', () {
    expect(formatIndianAmount(0), '0.00');
    expect(formatIndianAmount(7.5), '7.50');
    expect(formatIndianAmount(999.99), '999.99');
    expect(formatIndianAmount(1000), '1,000.00');
    expect(formatIndianAmount(12345.6), '12,345.60');
    expect(formatIndianAmount(123456.78), '1,23,456.78');
    expect(formatIndianAmount(1234567.89), '12,34,567.89');
    expect(formatIndianAmount(12345678.9), '1,23,45,678.90');
    expect(formatIndianAmount(123456789), '12,34,56,789.00');
  });

  test('formatIndianAmount handles negatives and other decimal counts', () {
    expect(formatIndianAmount(-1234567.89), '-12,34,567.89');
    expect(formatIndianAmount(-50), '-50.00');
    expect(formatIndianAmount(1234567, decimals: 0), '12,34,567');
  });
}
