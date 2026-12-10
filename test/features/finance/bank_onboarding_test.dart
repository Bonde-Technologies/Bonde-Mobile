import 'package:bonde/features/finance/finance_setup_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('birth dates format digits and reject impossible or future dates', () {
    final formatter = BirthDateInputFormatter();
    expect(
      formatter
          .formatEditUpdate(
            TextEditingValue.empty,
            const TextEditingValue(text: '19900102'),
          )
          .text,
      '1990-01-02',
    );
    expect(validBirthDate('1990-01-02'), isTrue);
    expect(validBirthDate('2000-02-30'), isFalse);
    expect(validBirthDate('2999-01-01'), isFalse);
    expect(validBirthDate('1990-1-2'), isFalse);
  });
}
