import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:events/src/core/utils/external_launcher.dart';
import 'package:events/src/core/utils/phone_normalizer.dart';

class FakeLauncherDelegate implements LauncherPlatformDelegate {
  final List<Uri> launchedUris = [];
  final List<String> copiedStrings = [];

  bool shouldFailNativeWhatsApp = false;
  bool shouldFailAllLaunches = false;
  bool shouldThrowPlatformException = false;

  @override
  Future<bool> launch(Uri uri, {LaunchMode mode = LaunchMode.externalApplication}) async {
    if (shouldThrowPlatformException) {
      throw PlatformException(code: 'ACTIVITY_NOT_FOUND', message: 'No activity found');
    }
    if (shouldFailAllLaunches) {
      return false;
    }
    if (shouldFailNativeWhatsApp && uri.scheme == 'whatsapp') {
      return false;
    }
    launchedUris.add(uri);
    return true;
  }

  @override
  Future<void> copyToClipboard(String text) async {
    copiedStrings.add(text);
  }
}

void main() {
  group('PhoneNormalizer', () {
    test('normalizes international numbers with + and whitespace', () {
      final res = PhoneNormalizer.toWhatsAppDigits('+966 50 123 4567');
      expect(res, equals('966501234567'));
    });

    test('normalizes international numbers with leading 00', () {
      final res = PhoneNormalizer.toWhatsAppDigits('00966501234567');
      expect(res, equals('966501234567'));
    });

    test('normalizes domestic numbers starting with 0 with default country code (Libya 218)', () {
      final res = PhoneNormalizer.toWhatsAppDigits('0927633595');
      expect(res, equals('218927633595'));
    });

    test('normalizes 9-digit domestic numbers starting with 9 (Libya)', () {
      final res = PhoneNormalizer.toWhatsAppDigits('927633595');
      expect(res, equals('218927633595'));
    });

    test('normalizes domestic numbers with explicit fallbackCountryCode', () {
      final res = PhoneNormalizer.toWhatsAppDigits('0501234567', fallbackCountryCode: '966');
      expect(res, equals('966501234567'));
    });

    test('normalizes Arabic-Indic digits correctly', () {
      final res = PhoneNormalizer.toWhatsAppDigits('٠٩٢٧٦٣٣٥٩٥');
      expect(res, equals('218927633595'));
    });

    test('normalizes numbers with dashes, parentheses and dots', () {
      final res = PhoneNormalizer.toWhatsAppDigits('(092) 763-35.95');
      expect(res, equals('218927633595'));
    });

    test('returns null for empty or too short numbers', () {
      expect(PhoneNormalizer.toWhatsAppDigits(''), isNull);
      expect(PhoneNormalizer.toWhatsAppDigits('   '), isNull);
      expect(PhoneNormalizer.toWhatsAppDigits('12345'), isNull);
    });

    test('formats valid E.164 with leading +', () {
      final res = PhoneNormalizer.toE164('0927633595');
      expect(res, equals('+218927633595'));
    });
  });

  group('ExternalLauncher URI Builders', () {
    test('builds valid WhatsApp chat URI with RFC 3986 encoding', () {
      const message = 'مرحباً! Test & check #1 + 100% 👍\nNew line';
      final uri = ExternalLauncher.whatsappChatUri('+966 50 123 4567', message);
      expect(uri, isNotNull);
      expect(uri!.scheme, equals('https'));
      expect(uri.host, equals('wa.me'));
      expect(uri.path, equals('/966501234567'));
      expect(uri.queryParameters['text'], equals(message));
    });

    test('builds native WhatsApp chat URI', () {
      final uri = ExternalLauncher.whatsappNativeChatUri('0927633595', 'Hello');
      expect(uri, isNotNull);
      expect(uri!.scheme, equals('whatsapp'));
      expect(uri.host, equals('send'));
      expect(uri.queryParameters['phone'], equals('218927633595'));
      expect(uri.queryParameters['text'], equals('Hello'));
    });

    test('builds WhatsApp chat URI without text query when text is empty', () {
      final uri = ExternalLauncher.whatsappChatUri('0927633595', '');
      expect(uri, isNotNull);
      expect(uri!.toString(), equals('https://wa.me/218927633595'));
    });

    test('builds native WhatsApp chat URI without text query when text is empty', () {
      final uri = ExternalLauncher.whatsappNativeChatUri('0927633595', '');
      expect(uri, isNotNull);
      expect(uri!.toString(), equals('whatsapp://send?phone=218927633595'));
    });

    test('builds Google Directions URI with coordinates', () {
      final uri = ExternalLauncher.googleDirectionsUri(24.7136, 46.6753);
      expect(uri.scheme, equals('https'));
      expect(uri.host, equals('www.google.com'));
      expect(uri.queryParameters['destination'], equals('24.7136,46.6753'));
      expect(uri.queryParameters['travelmode'], equals('driving'));
    });

    test('builds Google Directions URI with placeId', () {
      final uri = ExternalLauncher.googleDirectionsUri(24.7136, 46.6753, placeId: 'ChIJxyz');
      expect(uri.queryParameters['destination_place_id'], equals('ChIJxyz'));
    });

    test('builds Apple Maps URI', () {
      final uri = ExternalLauncher.appleMapsUri(24.7136, 46.6753);
      expect(uri.scheme, equals('https'));
      expect(uri.host, equals('maps.apple.com'));
      expect(uri.queryParameters['daddr'], equals('24.7136,46.6753'));
    });

    test('builds Waze navigation URI', () {
      final uri = ExternalLauncher.wazeUri(24.7136, 46.6753);
      expect(uri.scheme, equals('https'));
      expect(uri.host, equals('waze.com'));
      expect(uri.path, equals('/ul'));
      expect(uri.queryParameters['ll'], equals('24.7136,46.6753'));
    });

    test('builds standard geo: URI with label', () {
      final uri = ExternalLauncher.geoUri(24.7136, 46.6753, label: 'قاعة الرياض');
      expect(uri.scheme, equals('geo'));
      expect(uri.query, contains('24.7136,46.6753'));
    });

    test('builds phone tel: URI', () {
      final uri = ExternalLauncher.telUri('+966 50 123 4567');
      expect(uri.scheme, equals('tel'));
      expect(uri.path, equals('+966501234567'));
    });

    test('builds mailto: URI with subject and body', () {
      final uri = ExternalLauncher.mailtoUri('support@example.com', subject: 'Help', body: 'Question');
      expect(uri.scheme, equals('mailto'));
      expect(uri.path, equals('support@example.com'));
      expect(uri.queryParameters['subject'], equals('Help'));
      expect(uri.queryParameters['body'], equals('Question'));
    });
  });

  group('ExternalLauncher Execution & Fallback Chains', () {
    late FakeLauncherDelegate fakeDelegate;

    setUp(() {
      fakeDelegate = FakeLauncherDelegate();
      ExternalLauncher.setDelegateForTesting(fakeDelegate);
    });

    tearDown(() {
      ExternalLauncher.resetDelegate();
    });

    test('openWhatsAppChat succeeds via native scheme on first try', () async {
      final result = await ExternalLauncher.openWhatsAppChat('0501234567', 'Credentials');
      expect(result, equals(LaunchResult.opened));
      expect(fakeDelegate.launchedUris.length, equals(1));
      expect(fakeDelegate.launchedUris.first.scheme, equals('whatsapp'));
    });

    test('openWhatsAppChat falls back to wa.me when native scheme fails', () async {
      fakeDelegate.shouldFailNativeWhatsApp = true;
      final result = await ExternalLauncher.openWhatsAppChat('0501234567', 'Credentials');
      expect(result, equals(LaunchResult.fallbackBrowser));
      expect(fakeDelegate.launchedUris.length, equals(1));
      expect(fakeDelegate.launchedUris.first.scheme, equals('https'));
      expect(fakeDelegate.launchedUris.first.host, equals('wa.me'));
    });

    test('openWhatsAppChat falls back to clipboard when all launches fail', () async {
      fakeDelegate.shouldFailAllLaunches = true;
      final result = await ExternalLauncher.openWhatsAppChat('0501234567', 'SecretPass');
      expect(result, equals(LaunchResult.copied));
      expect(fakeDelegate.copiedStrings, contains('SecretPass'));
    });

    test('openWhatsAppCall launches native WhatsApp with empty message', () async {
      final result = await ExternalLauncher.openWhatsAppCall('0501234567');
      expect(result, equals(LaunchResult.opened));
      expect(fakeDelegate.launchedUris.length, equals(1));
      expect(fakeDelegate.launchedUris.first.scheme, equals('whatsapp'));
      expect(fakeDelegate.launchedUris.first.toString(), equals('whatsapp://send?phone=218501234567'));
    });

    test('openDirections succeeds via Google Maps', () async {
      final result = await ExternalLauncher.openDirections(24.7136, 46.6753);
      expect(result, equals(LaunchResult.opened));
      expect(fakeDelegate.launchedUris.first.host, equals('www.google.com'));
    });

    test('googleSearchUri encodes venue name and address cleanly', () {
      final uri = ExternalLauncher.googleSearchUri('Grand Hall, Riyadh');
      expect(uri.host, equals('www.google.com'));
      expect(uri.path, equals('/maps/search/'));
      expect(uri.queryParameters['api'], equals('1'));
      expect(uri.queryParameters['query'], equals('Grand Hall, Riyadh'));
    });

    test('openDirections treats (0,0) as missing and falls back to maps_url', () async {
      final result = await ExternalLauncher.openDirections(
        0.0,
        0.0,
        fallbackUrl: 'https://maps.app.goo.gl/TestPin',
        label: 'Royal Hall',
      );
      expect(result, equals(LaunchResult.opened));
      expect(
        fakeDelegate.launchedUris.first.toString(),
        equals('https://maps.app.goo.gl/TestPin'),
      );
    });

    test('openDirections falls back to Google search when coords and maps_url missing', () async {
      final result = await ExternalLauncher.openDirections(
        null,
        null,
        label: 'Grand Ballroom',
        address: 'King Fahd Rd, Riyadh',
      );
      expect(result, equals(LaunchResult.fallbackBrowser));
      final launched = fakeDelegate.launchedUris.first;
      expect(launched.path, equals('/maps/search/'));
      expect(launched.queryParameters['query'], equals('Grand Ballroom, King Fahd Rd, Riyadh'));
    });

    test('openDirections returns failed when location is completely empty', () async {
      var callbackInvoked = false;
      final result = await ExternalLauncher.openDirections(
        null,
        null,
        label: '   ',
        address: '',
        fallbackUrl: '',
        onEditVenueLocation: () => callbackInvoked = true,
      );
      expect(result, equals(LaunchResult.failed));
      expect(fakeDelegate.launchedUris, isEmpty);
      expect(callbackInvoked, isFalse);
    });

    test('openDirections falls back to clipboard on total launch failure', () async {
      fakeDelegate.shouldFailAllLaunches = true;
      final result = await ExternalLauncher.openDirections(24.7136, 46.6753);
      expect(result, equals(LaunchResult.copied));
      expect(fakeDelegate.copiedStrings.first, contains('24.7136,46.6753'));
    });

    test('PlatformExceptions are caught gracefully and never throw to UI', () async {
      fakeDelegate.shouldThrowPlatformException = true;
      final result = await ExternalLauncher.openWhatsAppChat('0501234567', 'SafeText');
      expect(result, equals(LaunchResult.copied));
      expect(fakeDelegate.copiedStrings, contains('SafeText'));
    });
  });
}

