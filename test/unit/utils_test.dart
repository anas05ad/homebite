import 'package:flutter_test/flutter_test.dart';
import 'package:homebite/core/utils/arabic_text.dart';
import 'package:homebite/core/utils/money.dart';
import 'package:homebite/core/utils/validators.dart';

void main() {
  group('Money', () {
    test('formats fils as JOD', () {
      expect(Money.format(4500), '4.50 د.أ');
      expect(Money.format(1125), '1.125 د.أ');
      expect(Money.format(18000), '18.00 د.أ');
      expect(Money.format(750), '0.75 د.أ');
    });

    test('parses user input including Arabic digits', () {
      expect(Money.parse('4.5'), 4500);
      expect(Money.parse('4'), 4000);
      expect(Money.parse('0.125'), 125);
      expect(Money.parse('٤٫٥'), 4500);
      expect(Money.parse('abc'), isNull);
      expect(Money.parse(''), isNull);
    });
  });

  group('Jordanian phone numbers', () {
    test('normalizes common formats', () {
      expect(Validators.normalizeJordanPhone('0791234567'), '+962791234567');
      expect(Validators.normalizeJordanPhone('791234567'), '+962791234567');
      expect(Validators.normalizeJordanPhone('+962 79 123 4567'), '+962791234567');
      expect(Validators.normalizeJordanPhone('00962781234567'), '+962781234567');
      expect(Validators.normalizeJordanPhone('٠٧٧١٢٣٤٥٦٧'), '+962771234567');
    });

    test('rejects non-Jordanian mobiles', () {
      expect(Validators.normalizeJordanPhone('0761234567'), isNull);
      expect(Validators.normalizeJordanPhone('065512345'), isNull);
      expect(Validators.normalizeJordanPhone('079123'), isNull);
    });
  });

  test('Arabic search ignores hamza, taa marbuta and diacritics', () {
    expect(ArabicText.matches('مقلوبة دجاج بيتية', 'مقلوبه'), isTrue);
    expect(ArabicText.matches('أكلات شعبية', 'اكلات'), isTrue);
    expect(ArabicText.matches('مَنْسَف بلدي', 'منسف'), isTrue);
    expect(ArabicText.matches('كيكة شوكولاتة', 'منسف'), isFalse);
  });
}
