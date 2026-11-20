import 'package:flutter_contacts/flutter_contacts.dart' as fc;
import 'package:permission_handler/permission_handler.dart' as ph;
import '../../domain/models/import_contact_model.dart';

enum ContactPermissionState {
  granted,
  denied,
  permanentlyDenied,
}

class PhoneContactsService {
  const PhoneContactsService();

  /// Checks the current device contact permission status without requesting it.
  Future<ContactPermissionState> checkPermission() async {
    final status = await fc.FlutterContacts.permissions.check(fc.PermissionType.read);
    if (status == fc.PermissionStatus.granted || status == fc.PermissionStatus.limited) {
      return ContactPermissionState.granted;
    } else if (status == fc.PermissionStatus.permanentlyDenied) {
      return ContactPermissionState.permanentlyDenied;
    }
    return ContactPermissionState.denied;
  }

  /// Requests runtime contact permission from the user.
  Future<ContactPermissionState> requestPermission() async {
    final status = await fc.FlutterContacts.permissions.request(fc.PermissionType.read);
    if (status == fc.PermissionStatus.granted || status == fc.PermissionStatus.limited) {
      return ContactPermissionState.granted;
    } else if (status == fc.PermissionStatus.permanentlyDenied) {
      return ContactPermissionState.permanentlyDenied;
    }
    return ContactPermissionState.denied;
  }

  /// Opens application system settings so user can manually enable contacts permission.
  Future<bool> openSettings() async {
    return ph.openAppSettings();
  }

  /// Retrieves device contacts with properties (name, phones, emails).
  /// Excludes thumbnail/photo bytes to optimize memory and performance.
  Future<List<ImportContactModel>> getContacts() async {
    final rawContacts = await fc.FlutterContacts.getAll(
      properties: {fc.ContactProperty.phone, fc.ContactProperty.email},
    );

    final List<ImportContactModel> contacts = [];

    for (final c in rawContacts) {
      final name = (c.displayName ?? '').trim();
      final phones = c.phones
          .map((p) => p.number.trim())
          .where((n) => n.isNotEmpty)
          .toSet()
          .toList();
      final emails = c.emails
          .map((e) => e.address.trim())
          .where((e) => e.isNotEmpty)
          .toSet()
          .toList();

      // Skip entries without any name and without any phone
      if (name.isEmpty && phones.isEmpty) {
        continue;
      }

      final selectedPhone = phones.isNotEmpty ? phones.first : '';
      final selectedEmail = emails.isNotEmpty ? emails.first : null;

      String? validationError;
      if (name.isEmpty) {
        validationError = 'Missing name';
      } else if (selectedPhone.isEmpty) {
        validationError = 'Missing phone number';
      }

      contacts.add(
        ImportContactModel(
          id: c.id ?? 'contact_${contacts.length}',
          name: name.isNotEmpty ? name : 'Unknown',
          phoneNumbers: phones,
          selectedPhone: selectedPhone,
          emails: emails,
          selectedEmail: selectedEmail,
          source: ImportSource.phoneContacts,
          isSelected: validationError == null,
          validationError: validationError,
        ),
      );
    }

    return contacts;
  }
}
