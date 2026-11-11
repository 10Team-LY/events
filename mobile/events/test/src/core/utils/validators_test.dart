import 'package:events/src/core/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Validators.phone', () {
    test('cleanPhone strips whitespace, dashes, and parentheses', () {
      expect(Validators.cleanPhone('+966 51-234 (5678)'), '+966512345678');
      expect(Validators.cleanPhone('  051-234-5678  '), '0512345678');
      expect(Validators.cleanPhone(null), '');
      expect(Validators.cleanPhone(''), '');
    });

    test(
      'isValidPhone accepts valid international, standard, and domestic numbers',
      () {
        // International with leading +
        expect(Validators.isValidPhone('+966512345678'), isTrue);
        expect(Validators.isValidPhone('+966598765432'), isTrue);
        expect(Validators.isValidPhone('+12025550123'), isTrue);
        expect(Validators.isValidPhone('+447911123456'), isTrue);

        // Domestic numbers starting with 0
        expect(Validators.isValidPhone('0512345678'), isTrue);
        expect(Validators.isValidPhone('0927633995'), isTrue);

        // Numbers with spaces or dashes
        expect(Validators.isValidPhone('+966 51 234 5678'), isTrue);
        expect(Validators.isValidPhone('051-234-5678'), isTrue);
        expect(Validators.isValidPhone('(051) 2345678'), isTrue);

        // Standard without +
        expect(Validators.isValidPhone('966512345678'), isTrue);
      },
    );

    test('isValidPhone rejects invalid numbers', () {
      expect(Validators.isValidPhone('abc-not-a-phone'), isFalse);
      expect(Validators.isValidPhone('123'), isFalse); // too short
      expect(Validators.isValidPhone('0123'), isFalse); // domestic too short
      expect(Validators.isValidPhone('+'), isFalse);
      expect(Validators.isValidPhone('+0123456789'), isFalse); // 0 after plus
      expect(
        Validators.isValidPhone('1234567890123456789'),
        isFalse,
      ); // too long
    });

    test('validatePhone returns null when optional and empty', () {
      expect(
        Validators.validatePhone(
          '',
          isRequired: false,
          invalidMessage: 'Invalid',
        ),
        isNull,
      );
      expect(
        Validators.validatePhone(
          null,
          isRequired: false,
          invalidMessage: 'Invalid',
        ),
        isNull,
      );
    });

    test('validatePhone returns error when required and empty', () {
      expect(
        Validators.validatePhone(
          '',
          isRequired: true,
          invalidMessage: 'Invalid',
          requiredMessage: 'Required',
        ),
        'Required',
      );
    });

    test('validatePhone returns invalidMessage when format is invalid', () {
      expect(
        Validators.validatePhone(
          'bad-phone',
          isRequired: false,
          invalidMessage: 'Invalid phone format',
        ),
        'Invalid phone format',
      );
    });
  });

  group('Validators.capacity', () {
    test('isValidCapacity accepts positive integers', () {
      expect(Validators.isValidCapacity('1'), isTrue);
      expect(Validators.isValidCapacity('500'), isTrue);
      expect(Validators.isValidCapacity('  1200  '), isTrue);
    });

    test('isValidCapacity rejects zero, negative numbers, and non-numeric', () {
      expect(Validators.isValidCapacity('0'), isFalse);
      expect(Validators.isValidCapacity('-10'), isFalse);
      expect(Validators.isValidCapacity('abc'), isFalse);
      expect(Validators.isValidCapacity('12.5'), isFalse);
    });

    test('validateCapacity handles optional vs required', () {
      expect(
        Validators.validateCapacity(
          '',
          isRequired: false,
          invalidMessage: 'Invalid',
        ),
        isNull,
      );
      expect(
        Validators.validateCapacity(
          '',
          isRequired: true,
          invalidMessage: 'Invalid',
          requiredMessage: 'Required',
        ),
        'Required',
      );
      expect(
        Validators.validateCapacity(
          '-5',
          isRequired: false,
          invalidMessage: 'Invalid',
        ),
        'Invalid',
      );
    });
  });

  group('Validators.coordinates', () {
    test('validateCoordinates accepts valid coordinates', () {
      expect(
        Validators.validateCoordinates(
          latitude: 24.7136,
          longitude: 46.6753,
          missingMessage: 'Missing',
          invalidCoordinatesMessage: 'Invalid',
        ),
        isNull,
      );
    });

    test('validateCoordinates rejects null coordinates', () {
      expect(
        Validators.validateCoordinates(
          latitude: null,
          longitude: 46.6753,
          missingMessage: 'Missing',
          invalidCoordinatesMessage: 'Invalid',
        ),
        'Missing',
      );
      expect(
        Validators.validateCoordinates(
          latitude: 24.7136,
          longitude: null,
          missingMessage: 'Missing',
          invalidCoordinatesMessage: 'Invalid',
        ),
        'Missing',
      );
    });

    test('validateCoordinates rejects (0, 0)', () {
      expect(
        Validators.validateCoordinates(
          latitude: 0.0,
          longitude: 0.0,
          missingMessage: 'Missing',
          invalidCoordinatesMessage: 'Invalid coordinates (0, 0)',
        ),
        'Invalid coordinates (0, 0)',
      );
    });

    test('validateCoordinates rejects out-of-range bounds', () {
      expect(
        Validators.validateCoordinates(
          latitude: 95.0,
          longitude: 46.0,
          missingMessage: 'Missing',
          invalidCoordinatesMessage: 'Invalid bounds',
        ),
        'Invalid bounds',
      );
      expect(
        Validators.validateCoordinates(
          latitude: 24.0,
          longitude: 195.0,
          missingMessage: 'Missing',
          invalidCoordinatesMessage: 'Invalid bounds',
        ),
        'Invalid bounds',
      );
    });
  });

  group('Validators.text', () {
    test('validateName checks required and minLength', () {
      expect(
        Validators.validateName('', requiredMessage: 'Required'),
        'Required',
      );
      expect(
        Validators.validateName(
          'A',
          minLength: 2,
          requiredMessage: 'Required',
          tooShortMessage: 'Too short',
        ),
        'Too short',
      );
      expect(
        Validators.validateName('Al Olaya', requiredMessage: 'Required'),
        isNull,
      );
    });

    test('validateAddress checks required and minLength', () {
      expect(
        Validators.validateAddress('', requiredMessage: 'Required'),
        'Required',
      );
      expect(
        Validators.validateAddress(
          'Ab',
          minLength: 3,
          requiredMessage: 'Required',
          tooShortMessage: 'Too short',
        ),
        'Too short',
      );
      expect(
        Validators.validateAddress(
          'King Fahd Road',
          requiredMessage: 'Required',
        ),
        isNull,
      );
    });
  });
}
