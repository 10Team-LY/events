import 'package:flutter_test/flutter_test.dart';
import 'package:events/src/features/contacts_import/data/services/vcf_parser_service.dart';
import 'package:events/src/features/contacts_import/domain/models/import_contact_model.dart';

void main() {
  const parser = VcfParserService();

  group('VcfParserService Tests', () {
    test('parses empty or whitespace input safely', () {
      expect(parser.parseVcfText(''), isEmpty);
      expect(parser.parseVcfText('   \n\n  '), isEmpty);
    });

    test('parses vCard 3.0 with standard UTF-8 name and single phone', () {
      const vcf = '''
BEGIN:VCARD
VERSION:3.0
FN:John Doe
N:Doe;John;;;
TEL;TYPE=CELL:+218927633595
EMAIL;TYPE=INTERNET:john.doe@example.com
END:VCARD
''';
      final contacts = parser.parseVcfText(vcf);
      expect(contacts.length, 1);
      final contact = contacts.first;
      expect(contact.name, 'John Doe');
      expect(contact.selectedPhone, '+218927633595');
      expect(contact.phoneNumbers, ['+218927633595']);
      expect(contact.emails, ['john.doe@example.com']);
      expect(contact.selectedEmail, 'john.doe@example.com');
      expect(contact.isValid, isTrue);
      expect(contact.source, ImportSource.vcfFile);
    });

    test('parses Arabic UTF-8 name accurately in vCard 3.0 / 4.0', () {
      const vcf = '''
BEGIN:VCARD
VERSION:3.0
FN:محمود أبو قمر
N:أبو قمر;محمود;;;
TEL;TYPE=CELL:0927633595
EMAIL:mahmoud@example.com
END:VCARD
''';
      final contacts = parser.parseVcfText(vcf);
      expect(contacts.length, 1);
      expect(contacts.first.name, 'محمود أبو قمر');
      expect(contacts.first.selectedPhone, '0927633595');
      expect(contacts.first.emails, ['mahmoud@example.com']);
      expect(contacts.first.isValid, isTrue);
    });

    test('parses vCard 2.1 with Quoted-Printable Arabic encoding', () {
      // "سامي خليل" encoded in Quoted-Printable UTF-8:
      // س: =D8=B3
      // ا: =D8=A7
      // م: =D9=85
      // ي: =D9=8A
      // space:  
      // خ: =D8=AE
      // ل: =D9=84
      // ي: =D9=8A
      // ل: =D9=84
      const vcf = '''
BEGIN:VCARD
VERSION:2.1
N;CHARSET=UTF-8;ENCODING=QUOTED-PRINTABLE:=D8=AE=D9=84=D9=8A=D9=84;=D8=B3=D8=A7=D9=85=D9=8A;;;
FN;CHARSET=UTF-8;ENCODING=QUOTED-PRINTABLE:=D8=B3=D8=A7=D9=85=D9=8A =D8=AE=D9=84=D9=8A=D9=84
TEL;CELL;VOICE:+218912345678
END:VCARD
''';
      final contacts = parser.parseVcfText(vcf);
      expect(contacts.length, 1);
      expect(contacts.first.name, 'سامي خليل');
      expect(contacts.first.selectedPhone, '+218912345678');
    });

    test('handles multiple contacts in a single VCF file', () {
      const vcf = '''
BEGIN:VCARD
VERSION:3.0
FN:Contact One
TEL;TYPE=CELL:0911111111
END:VCARD
BEGIN:VCARD
VERSION:3.0
FN:Contact Two
TEL;TYPE=CELL:0922222222
END:VCARD
BEGIN:VCARD
VERSION:3.0
FN:Contact Three
TEL;TYPE=CELL:0933333333
END:VCARD
''';
      final contacts = parser.parseVcfText(vcf);
      expect(contacts.length, 3);
      expect(contacts[0].name, 'Contact One');
      expect(contacts[0].selectedPhone, '0911111111');
      expect(contacts[1].name, 'Contact Two');
      expect(contacts[1].selectedPhone, '0922222222');
      expect(contacts[2].name, 'Contact Three');
      expect(contacts[2].selectedPhone, '0933333333');
    });

    test('handles contacts with multiple phone numbers and multiple emails', () {
      const vcf = '''
BEGIN:VCARD
VERSION:3.0
FN:Multi Contact
TEL;TYPE=HOME:+218911234567
TEL;TYPE=WORK:+218921234567
TEL;TYPE=CELL:+218931234567
EMAIL;TYPE=WORK:work@example.com
EMAIL;TYPE=HOME:home@example.com
END:VCARD
''';
      final contacts = parser.parseVcfText(vcf);
      expect(contacts.length, 1);
      final c = contacts.first;
      expect(c.hasMultiplePhones, isTrue);
      expect(c.phoneNumbers.length, 3);
      expect(c.phoneNumbers, ['+218911234567', '+218921234567', '+218931234567']);
      expect(c.selectedPhone, '+218911234567');
      expect(c.hasMultipleEmails, isTrue);
      expect(c.emails, ['work@example.com', 'home@example.com']);
      expect(c.selectedEmail, 'work@example.com');
    });

    test('unfolds folded multiline entries correctly', () {
      const vcf = '''
BEGIN:VCARD
VERSION:3.0
FN:Very Long Folded
  Name Here
TEL;TYPE=CELL:0912
 345678
EMAIL:user.name@
 very-long-domain.com
END:VCARD
''';
      final contacts = parser.parseVcfText(vcf);
      expect(contacts.length, 1);
      final c = contacts.first;
      expect(c.name, 'Very Long Folded Name Here');
      expect(c.selectedPhone, '0912345678');
      expect(c.emails.first, 'user.name@very-long-domain.com');
    });

    test('handles missing FN by falling back to structured N', () {
      const vcf = '''
BEGIN:VCARD
VERSION:3.0
N:Al-Mansouri;Tariq;;;
TEL;TYPE=CELL:0914567890
END:VCARD
''';
      final contacts = parser.parseVcfText(vcf);
      expect(contacts.length, 1);
      expect(contacts.first.name, 'Tariq Al-Mansouri');
    });

    test('flags missing name or missing phone with validationError', () {
      const vcf = '''
BEGIN:VCARD
VERSION:3.0
FN:
N:;;;;
TEL;TYPE=CELL:0912345678
END:VCARD
BEGIN:VCARD
VERSION:3.0
FN:No Phone Contact
EMAIL:nophone@test.com
END:VCARD
''';
      final contacts = parser.parseVcfText(vcf);
      expect(contacts.length, 2);
      expect(contacts[0].validationError, 'Missing name');
      expect(contacts[0].isValid, isFalse);
      expect(contacts[1].validationError, 'Missing phone number');
      expect(contacts[1].isValid, isFalse);
    });

    test('recovers gracefully from malformed or corrupted vCard blocks', () {
      const vcf = '''
NOT A VCARD AT ALL
CORRUPT CONTENT
:::
BEGIN:VCARD
VERSION:3.0
FN:Good Contact
TEL;TYPE=CELL:0919999999
END:VCARD
GARBAGE HERE
BEGIN:VCARD
CORRUPT_WITHOUT_END
''';
      final contacts = parser.parseVcfText(vcf);
      expect(contacts.length, 1);
      expect(contacts.first.name, 'Good Contact');
      expect(contacts.first.selectedPhone, '0919999999');
    });
  });
}
