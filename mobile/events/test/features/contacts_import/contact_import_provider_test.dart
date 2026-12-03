import 'package:flutter_test/flutter_test.dart';
import 'package:events/src/features/contacts_import/domain/models/import_contact_model.dart';
import 'package:events/src/features/contacts_import/presentation/providers/contact_import_provider.dart';

void main() {
  group('ContactImportProvider Tests', () {
    test('initializes and detects duplicates from known phones', () async {
      final provider = ContactImportProvider(
        target: ImportTarget.guests,
        existingPhones: ['+218927633595'],
      );
      await provider.initLocalRecords();

      final raw = [
        ImportContactModel(
          id: '1',
          name: 'Ahmed',
          phoneNumbers: ['0927633595'],
          selectedPhone: '0927633595',
          source: ImportSource.vcfFile,
        ),
        ImportContactModel(
          id: '2',
          name: 'Salem',
          phoneNumbers: ['0912345678'],
          selectedPhone: '0912345678',
          source: ImportSource.vcfFile,
        ),
      ];

      provider.setContacts(raw);

      expect(provider.totalCount, 2);
      expect(provider.duplicateCount, 1);
      expect(provider.validCount, 1);
      expect(provider.selectedCount, 1);

      // Contact 1 is duplicate because 0927633595 normalizes to +218927633595
      final c1 = provider.allContacts.firstWhere((c) => c.name == 'Ahmed');
      expect(c1.isDuplicate, isTrue);
      expect(c1.isSelected, isFalse);

      // Contact 2 is valid and selected by default
      final c2 = provider.allContacts.firstWhere((c) => c.name == 'Salem');
      expect(c2.isDuplicate, isFalse);
      expect(c2.isSelected, isTrue);
    });

    test('detects duplicates within the import batch', () {
      final provider = ContactImportProvider(
        target: ImportTarget.guests,
      );

      final raw = [
        ImportContactModel(
          id: '1',
          name: 'User One',
          phoneNumbers: ['0912345678'],
          selectedPhone: '0912345678',
          source: ImportSource.phoneContacts,
        ),
        ImportContactModel(
          id: '2',
          name: 'User Two',
          phoneNumbers: ['0912345678'],
          selectedPhone: '0912345678',
          source: ImportSource.phoneContacts,
        ),
      ];

      provider.setContacts(raw);
      expect(provider.totalCount, 2);
      expect(provider.duplicateCount, 1);
      expect(provider.validCount, 1);
      expect(provider.allContacts[1].duplicateReason, contains('Duplicate phone in this import'));
    });

    test('select all and deselect all work accurately', () {
      final provider = ContactImportProvider(
        target: ImportTarget.guests,
      );

      final raw = [
        ImportContactModel(
          id: '1',
          name: 'Salem',
          phoneNumbers: ['0911111111'],
          selectedPhone: '0911111111',
          source: ImportSource.vcfFile,
        ),
        ImportContactModel(
          id: '2',
          name: 'Omar',
          phoneNumbers: ['0922222222'],
          selectedPhone: '0922222222',
          source: ImportSource.vcfFile,
        ),
      ];

      provider.setContacts(raw);
      expect(provider.selectedCount, 2);
      expect(provider.isAllSelected, isTrue);

      provider.deselectAll();
      expect(provider.selectedCount, 0);
      expect(provider.isAllSelected, isFalse);

      provider.selectAll();
      expect(provider.selectedCount, 2);
      expect(provider.isAllSelected, isTrue);
    });

    test('switches selected phone when contact has multiple phones', () {
      final provider = ContactImportProvider(
        target: ImportTarget.guests,
        existingPhones: ['+218911111111'],
      );
      provider.initLocalRecords();

      final raw = [
        ImportContactModel(
          id: '1',
          name: 'Multi User',
          phoneNumbers: ['0922222222', '0911111111'],
          selectedPhone: '0922222222',
          source: ImportSource.phoneContacts,
        ),
      ];

      provider.setContacts(raw);
      final c = provider.allContacts.first;
      expect(c.isDuplicate, isFalse);
      expect(c.selectedPhone, '+218922222222');

      // Switch to phone 2 (which is in existingPhones)
      provider.selectPhoneNumber(c, '0911111111');
      expect(c.selectedPhone, '+218911111111');
      expect(c.isDuplicate, isTrue);
      expect(c.isSelected, isFalse);
    });

    test('filters with Arabic normalization and phone digits search', () {
      final provider = ContactImportProvider(
        target: ImportTarget.guests,
      );

      final raw = [
        ImportContactModel(
          id: '1',
          name: 'أحمد محمود',
          phoneNumbers: ['0912345678'],
          selectedPhone: '0912345678',
          source: ImportSource.vcfFile,
        ),
        ImportContactModel(
          id: '2',
          name: 'خالد سالم',
          phoneNumbers: ['0929999999'],
          selectedPhone: '0929999999',
          source: ImportSource.vcfFile,
        ),
      ];

      provider.setContacts(raw);

      // Search without Hamza "احمد" should match "أحمد"
      provider.setSearchQuery('احمد');
      expect(provider.filteredContacts.length, 1);
      expect(provider.filteredContacts.first.name, 'أحمد محمود');

      // Search by phone digits
      provider.setSearchQuery('9999');
      expect(provider.filteredContacts.length, 1);
      expect(provider.filteredContacts.first.name, 'خالد سالم');

      // Filter chips
      provider.setSearchQuery('');
      provider.setFilter(ContactFilter.valid);
      expect(provider.filteredContacts.length, 2);

      provider.setFilter(ContactFilter.duplicates);
      expect(provider.filteredContacts.length, 0);
    });

    test('staff import starts with zero contacts selected and preserves manual selection on phone switch', () {
      final provider = ContactImportProvider(
        target: ImportTarget.staff,
        existingPhones: ['+218911111111'],
      );
      provider.initLocalRecords();

      final raw = [
        ImportContactModel(
          id: '1',
          name: 'Gate Candidate A',
          phoneNumbers: ['0922222222', '0911111111'],
          selectedPhone: '0922222222',
          source: ImportSource.phoneContacts,
        ),
        ImportContactModel(
          id: '2',
          name: 'Gate Candidate B',
          phoneNumbers: ['0933333333'],
          selectedPhone: '0933333333',
          source: ImportSource.vcfFile,
        ),
      ];

      provider.setContacts(raw);

      expect(provider.validCount, 2);
      expect(provider.selectedCount, 0);
      expect(provider.isAllSelected, isFalse);
      expect(provider.allContacts.every((c) => !c.isSelected), isTrue);

      // Switching phone number on unselected staff contact keeps it unselected
      final c1 = provider.allContacts.first;
      provider.selectPhoneNumber(c1, '0922222222');
      expect(c1.isSelected, isFalse);

      // Organizer manually collects Candidate B only
      final c2 = provider.allContacts[1];
      provider.toggleSelection(c2);
      expect(provider.selectedCount, 1);
      expect(provider.getSelectedValidContacts().map((c) => c.name).toList(), [
        'Gate Candidate B',
      ]);

      // Selecting duplicate phone forces selection off
      provider.toggleSelection(c1);
      expect(c1.isSelected, isTrue);
      provider.selectPhoneNumber(c1, '0911111111');
      expect(c1.isDuplicate, isTrue);
      expect(c1.isSelected, isFalse);
    });
  });
}
