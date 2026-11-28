import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:events/l10n/app_localizations.dart';
import '../widgets/app_toast.dart';
import 'phone_normalizer.dart';

/// Typed result returned by [ExternalLauncher] operations.
enum LaunchResult {
  /// The target application was successfully opened.
  opened,

  /// Opened in an external web browser fallback.
  fallbackBrowser,

  /// Application unavailable; content was safely copied to the clipboard.
  copied,

  /// Launch failed completely and could not be handled.
  failed,
}

/// Abstract delegate allowing tests to mock platform launcher and clipboard interactions.
abstract class LauncherPlatformDelegate {
  Future<bool> launch(
    Uri uri, {
    LaunchMode mode = LaunchMode.externalApplication,
  });
  Future<void> copyToClipboard(String text);
}

class DefaultLauncherPlatformDelegate implements LauncherPlatformDelegate {
  const DefaultLauncherPlatformDelegate();

  @override
  Future<bool> launch(
    Uri uri, {
    LaunchMode mode = LaunchMode.externalApplication,
  }) async {
    return launchUrl(uri, mode: mode);
  }

  @override
  Future<void> copyToClipboard(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
  }
}

/// Centralized external launcher service for GuestFlow.
///
/// Ensures compliance with Android 11+ package visibility, eliminates canLaunchUrl
/// gating on HTTPS URLs, normalizes WhatsApp numbers to digits-only format,
/// properly encodes all URI components, and provides structured fallback chains.
class ExternalLauncher {
  ExternalLauncher._();

  static LauncherPlatformDelegate _delegate =
      const DefaultLauncherPlatformDelegate();

  @visibleForTesting
  static void setDelegateForTesting(LauncherPlatformDelegate delegate) {
    _delegate = delegate;
  }

  @visibleForTesting
  static void resetDelegate() {
    _delegate = const DefaultLauncherPlatformDelegate();
  }

  static void _log(String message) {
    if (kDebugMode) {
      debugPrint('[ExternalLauncher] $message');
    }
  }

  // ===========================================================================
  // Pure URI Builders (Unit-testable, no platform channel dependencies)
  // ===========================================================================

  /// Builds a WhatsApp chat URI using international digits only (e.g. `966501234567`).
  /// Message text is encoded with RFC 3986 component encoding.
  static Uri? whatsappChatUri(
    String rawPhone,
    String text, {
    String fallbackCountryCode = PhoneNormalizer.defaultCountryCode,
  }) {
    final digits = PhoneNormalizer.toWhatsAppDigits(
      rawPhone,
      fallbackCountryCode: fallbackCountryCode,
    );
    if (digits == null) return null;
    if (text.isEmpty) {
      return Uri.parse('https://wa.me/$digits');
    }
    final encodedText = Uri.encodeComponent(text);
    return Uri.parse('https://wa.me/$digits?text=$encodedText');
  }

  /// Builds a native app WhatsApp URI (`whatsapp://send?phone=...`).
  static Uri? whatsappNativeChatUri(
    String rawPhone,
    String text, {
    String fallbackCountryCode = PhoneNormalizer.defaultCountryCode,
  }) {
    final digits = PhoneNormalizer.toWhatsAppDigits(
      rawPhone,
      fallbackCountryCode: fallbackCountryCode,
    );
    if (digits == null) return null;
    if (text.isEmpty) {
      return Uri.parse('whatsapp://send?phone=$digits');
    }
    final encodedText = Uri.encodeComponent(text);
    return Uri.parse('whatsapp://send?phone=$digits&text=$encodedText');
  }

  /// Builds a WhatsApp share URI without a specific recipient phone number.
  static Uri whatsappShareUri(String text) {
    final encodedText = Uri.encodeComponent(text);
    return Uri.parse('https://wa.me/?text=$encodedText');
  }

  /// Builds a native app WhatsApp share URI without a specific recipient phone number.
  static Uri whatsappNativeShareUri(String text) {
    final encodedText = Uri.encodeComponent(text);
    return Uri.parse('whatsapp://send?text=$encodedText');
  }

  /// Builds a Google Maps search URI from venue name and/or address.
  static Uri googleSearchUri(String query) {
    return Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(query.trim())}',
    );
  }

  /// Builds a Google Maps driving directions URI from coordinates.
  static Uri googleDirectionsUri(double lat, double lng, {String? placeId}) {
    if (placeId != null && placeId.isNotEmpty) {
      return Uri.parse(
        'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&destination_place_id=${Uri.encodeComponent(placeId)}&travelmode=driving',
      );
    }
    return Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=driving',
    );
  }

  /// Builds an Apple Maps directions URI.
  static Uri appleMapsUri(double lat, double lng) {
    return Uri.parse('https://maps.apple.com/?daddr=$lat,$lng');
  }

  /// Builds a Waze navigation URI.
  static Uri wazeUri(double lat, double lng) {
    return Uri.parse('https://waze.com/ul?ll=$lat,$lng&navigate=yes');
  }

  /// Builds a standard `geo:` URI for Android intent dispatch.
  static Uri geoUri(double lat, double lng, {String? label}) {
    if (label != null && label.isNotEmpty) {
      return Uri.parse(
        'geo:$lat,$lng?q=$lat,$lng(${Uri.encodeComponent(label)})',
      );
    }
    return Uri.parse('geo:$lat,$lng?q=$lat,$lng');
  }

  /// Builds a phone dialer URI.
  static Uri telUri(String rawPhone) {
    final clean = rawPhone.replaceAll(RegExp(r'[\s\-\(\)]'), '');
    return Uri.parse('tel:$clean');
  }

  /// Builds an email mailto URI.
  static Uri mailtoUri(String email, {String? subject, String? body}) {
    final queryParams = <String, String>{};
    if (subject != null && subject.isNotEmpty) queryParams['subject'] = subject;
    if (body != null && body.isNotEmpty) queryParams['body'] = body;

    return Uri(
      scheme: 'mailto',
      path: email.trim(),
      queryParameters: queryParams.isNotEmpty ? queryParams : null,
    );
  }

  // ===========================================================================
  // Launch Operations with Fallback Chains
  // ===========================================================================

  /// Opens a WhatsApp chat conversation with the given [rawPhone] and prefilled [text].
  ///
  /// Fallback Chain:
  /// 1. Try native scheme `whatsapp://send?phone=...` (directly opens app if installed)
  /// 2. Try web link `https://wa.me/...` (Android app picker / Chrome)
  /// 3. If both fail or WhatsApp is absent: Copy message text to clipboard and show an informative toast.
  static Future<LaunchResult> openWhatsAppChat(
    String rawPhone,
    String text, {
    BuildContext? context,
    String fallbackCountryCode = PhoneNormalizer.defaultCountryCode,
  }) async {
    final digits = PhoneNormalizer.toWhatsAppDigits(
      rawPhone,
      fallbackCountryCode: fallbackCountryCode,
    );

    if (digits == null) {
      _log('openWhatsAppChat: invalid phone number: "$rawPhone"');
      if (context != null && context.mounted) {
        final l10n = AppLocalizations.of(context);
        AppToast.error(context, l10n?.invalidPhone ?? 'Invalid phone number.');
      }
      return LaunchResult.failed;
    }

    final nativeUri = whatsappNativeChatUri(
      rawPhone,
      text,
      fallbackCountryCode: fallbackCountryCode,
    );
    final webUri = whatsappChatUri(
      rawPhone,
      text,
      fallbackCountryCode: fallbackCountryCode,
    );

    // 1. Try Native Scheme
    if (nativeUri != null) {
      try {
        _log('openWhatsAppChat: attempting native launch: $nativeUri');
        final launched = await _delegate.launch(
          nativeUri,
          mode: LaunchMode.externalApplication,
        );
        _log('openWhatsAppChat: native launch result: $launched');
        if (launched) return LaunchResult.opened;
      } catch (e) {
        _log('openWhatsAppChat: native launch threw: $e');
      }
    }

    // 2. Try wa.me HTTPS fallback (NO canLaunchUrl gating on Android)
    if (webUri != null) {
      try {
        _log('openWhatsAppChat: attempting web fallback launch: $webUri');
        final launched = await _delegate.launch(
          webUri,
          mode: LaunchMode.externalApplication,
        );
        _log('openWhatsAppChat: web fallback result: $launched');
        if (launched) return LaunchResult.fallbackBrowser;
      } catch (e) {
        _log('openWhatsAppChat: web fallback threw: $e');
      }
    }

    // 3. Fallback: Copy to clipboard
    try {
      _log('openWhatsAppChat: copying to clipboard fallback');
      final fallbackContent = text.isNotEmpty ? text : rawPhone;
      await _delegate.copyToClipboard(fallbackContent);
      if (context != null && context.mounted) {
        final l10n = AppLocalizations.of(context);
        AppToast.info(
          context,
          text.isNotEmpty
              ? (l10n?.credentialsCopied ??
                    'WhatsApp is not available. The message was copied to your clipboard.')
              : (l10n?.couldNotOpenWhatsApp ?? 'Could not open WhatsApp.'),
        );
      }
      return LaunchResult.copied;
    } catch (e) {
      _log('openWhatsAppChat: clipboard fallback failed: $e');
      return LaunchResult.failed;
    }
  }

  /// Opens WhatsApp for [rawPhone] to initiate a WhatsApp call.
  ///
  /// Since WhatsApp does not offer a public automated VoIP direct-dial URI,
  /// this safely deep-links directly to the contact's conversation in WhatsApp,
  /// placing the user one tap away from the voice call button at the top of the chat.
  static Future<LaunchResult> openWhatsAppCall(
    String rawPhone, {
    BuildContext? context,
    String fallbackCountryCode = PhoneNormalizer.defaultCountryCode,
  }) async {
    return openWhatsAppChat(
      rawPhone,
      '',
      context: context,
      fallbackCountryCode: fallbackCountryCode,
    );
  }

  /// Opens WhatsApp share with prefilled [text] (no recipient specified).
  static Future<LaunchResult> openWhatsAppShare(
    String text, {
    BuildContext? context,
  }) async {
    final nativeUri = whatsappNativeShareUri(text);
    final webUri = whatsappShareUri(text);

    // 1. Try Native Scheme
    try {
      _log('openWhatsAppShare: attempting native launch: $nativeUri');
      final launched = await _delegate.launch(
        nativeUri,
        mode: LaunchMode.externalApplication,
      );
      _log('openWhatsAppShare: native launch result: $launched');
      if (launched) return LaunchResult.opened;
    } catch (e) {
      _log('openWhatsAppShare: native launch threw: $e');
    }

    // 2. Try wa.me HTTPS fallback
    try {
      _log('openWhatsAppShare: attempting web fallback launch: $webUri');
      final launched = await _delegate.launch(
        webUri,
        mode: LaunchMode.externalApplication,
      );
      _log('openWhatsAppShare: web fallback result: $launched');
      if (launched) return LaunchResult.fallbackBrowser;
    } catch (e) {
      _log('openWhatsAppShare: web fallback threw: $e');
    }

    // 3. Fallback: Copy to clipboard
    try {
      _log('openWhatsAppShare: copying to clipboard fallback');
      await _delegate.copyToClipboard(text);
      if (context != null && context.mounted) {
        final l10n = AppLocalizations.of(context);
        AppToast.info(
          context,
          l10n?.directionsCopiedToast ??
              'WhatsApp is not available. Content copied to clipboard.',
        );
      }
      return LaunchResult.copied;
    } catch (e) {
      _log('openWhatsAppShare: clipboard fallback failed: $e');
      return LaunchResult.failed;
    }
  }

  /// Opens turn-by-turn directions to [lat], [lng].
  ///
  /// Fallback Chain:
  /// 1. Valid coordinates (`lat`, `lng`, non-zero): Google Maps driving -> `geo:` intent -> Apple Maps -> copy link
  /// 2. `fallbackUrl` (`maps_url`)
  /// 3. Google Maps search by [label] + [address]
  /// 4. Actionable "Add venue location" toast with optional [onEditVenueLocation] shortcut
  static Future<LaunchResult> openDirections(
    double? lat,
    double? lng, {
    String? placeId,
    String? label,
    String? address,
    String? fallbackUrl,
    VoidCallback? onEditVenueLocation,
    BuildContext? context,
  }) async {
    final hasValidCoords =
        lat != null && lng != null && !(lat == 0.0 && lng == 0.0);

    // If coordinates are missing, try maps_url -> name+address search -> actionable toast
    if (!hasValidCoords) {
      if (fallbackUrl != null && fallbackUrl.trim().isNotEmpty) {
        return openUrl(fallbackUrl, context: context);
      }

      final searchParts = <String>[
        if (label != null && label.trim().isNotEmpty) label.trim(),
        if (address != null && address.trim().isNotEmpty) address.trim(),
      ];
      if (searchParts.isNotEmpty) {
        final searchUri = googleSearchUri(searchParts.join(', '));
        try {
          _log('openDirections: attempting name/address search: $searchUri');
          final launched = await _delegate.launch(
            searchUri,
            mode: LaunchMode.externalApplication,
          );
          _log('openDirections: search launch result: $launched');
          if (launched) return LaunchResult.fallbackBrowser;
        } catch (e) {
          _log('openDirections: search launch threw: $e');
        }
      }

      _log('openDirections: missing coordinates, fallbackUrl, and search query');
      if (context != null && context.mounted) {
        final isAr = Localizations.maybeLocaleOf(context)?.languageCode == 'ar';
        AppToast.warning(
          context,
          isAr
              ? 'أضف موقع القاعة لفتح الاتجاهات.'
              : 'Add venue location to open directions.',
          actionLabel: onEditVenueLocation != null
              ? (isAr ? 'إضافة موقع' : 'Add location')
              : null,
          onAction: onEditVenueLocation,
        );
      }
      return LaunchResult.failed;
    }

    final googleUri = googleDirectionsUri(lat, lng, placeId: placeId);
    final geo = geoUri(lat, lng, label: label);
    final apple = appleMapsUri(lat, lng);

    // 1. Google Maps driving directions URL
    try {
      _log('openDirections: attempting Google directions: $googleUri');
      final launched = await _delegate.launch(
        googleUri,
        mode: LaunchMode.externalApplication,
      );
      _log('openDirections: Google directions result: $launched');
      if (launched) return LaunchResult.opened;
    } catch (e) {
      _log('openDirections: Google directions threw: $e');
    }

    // 2. geo: URI Intent (Android platform map picker)
    try {
      _log('openDirections: attempting geo intent: $geo');
      final launched = await _delegate.launch(
        geo,
        mode: LaunchMode.externalApplication,
      );
      _log('openDirections: geo intent result: $launched');
      if (launched) return LaunchResult.opened;
    } catch (e) {
      _log('openDirections: geo intent threw: $e');
    }

    // 3. Apple Maps
    try {
      _log('openDirections: attempting Apple Maps: $apple');
      final launched = await _delegate.launch(
        apple,
        mode: LaunchMode.externalApplication,
      );
      _log('openDirections: Apple Maps result: $launched');
      if (launched) return LaunchResult.opened;
    } catch (e) {
      _log('openDirections: Apple Maps threw: $e');
    }

    // 4. Fallback: Copy link
    try {
      final fallbackLink = googleUri.toString();
      await _delegate.copyToClipboard(fallbackLink);
      if (context != null && context.mounted) {
        final l10n = AppLocalizations.of(context);
        AppToast.info(
          context,
          l10n?.directionsCopiedToast ?? 'Directions link copied to clipboard.',
        );
      }
      return LaunchResult.copied;
    } catch (e) {
      _log('openDirections: clipboard fallback failed: $e');
      return LaunchResult.failed;
    }
  }

  /// Opens Apple Maps directly.
  static Future<LaunchResult> openAppleMaps(
    double lat,
    double lng, {
    BuildContext? context,
  }) async {
    final uri = appleMapsUri(lat, lng);
    return openUrl(uri.toString(), context: context);
  }

  /// Opens Waze navigation directly.
  static Future<LaunchResult> openWaze(
    double lat,
    double lng, {
    BuildContext? context,
  }) async {
    final uri = wazeUri(lat, lng);
    return openUrl(uri.toString(), context: context);
  }

  /// Launches the device phone dialer for [rawPhone].
  static Future<LaunchResult> openPhone(
    String rawPhone, {
    BuildContext? context,
  }) async {
    final uri = telUri(rawPhone);
    try {
      _log('openPhone: launching $uri');
      final launched = await _delegate.launch(
        uri,
        mode: LaunchMode.externalApplication,
      );
      _log('openPhone: result: $launched');
      if (launched) return LaunchResult.opened;

      if (context != null && context.mounted) {
        final l10n = AppLocalizations.of(context);
        AppToast.error(
          context,
          l10n?.couldNotLaunchPhone ?? 'Could not launch phone dialer.',
        );
      }
      return LaunchResult.failed;
    } catch (e) {
      _log('openPhone: threw: $e');
      if (context != null && context.mounted) {
        final l10n = AppLocalizations.of(context);
        AppToast.error(
          context,
          l10n?.couldNotLaunchPhone ?? 'Could not launch phone dialer.',
        );
      }
      return LaunchResult.failed;
    }
  }

  /// Launches default email client with [email], [subject], and [body].
  static Future<LaunchResult> openEmail(
    String email, {
    String? subject,
    String? body,
    BuildContext? context,
  }) async {
    final uri = mailtoUri(email, subject: subject, body: body);
    try {
      _log('openEmail: launching $uri');
      final launched = await _delegate.launch(
        uri,
        mode: LaunchMode.externalApplication,
      );
      _log('openEmail: result: $launched');
      if (launched) return LaunchResult.opened;

      if (context != null && context.mounted) {
        AppToast.error(context, 'Could not open email application.');
      }
      return LaunchResult.failed;
    } catch (e) {
      _log('openEmail: threw: $e');
      if (context != null && context.mounted) {
        AppToast.error(context, 'Could not open email application.');
      }
      return LaunchResult.failed;
    }
  }

  /// Opens an arbitrary URL with [LaunchMode.externalApplication].
  /// Gating via canLaunchUrl is intentionally omitted to avoid Android 11+ package visibility traps.
  static Future<LaunchResult> openUrl(
    String urlString, {
    BuildContext? context,
    LaunchMode mode = LaunchMode.externalApplication,
  }) async {
    final trimmed = urlString.trim();
    if (trimmed.isEmpty) {
      _log('openUrl: empty URL');
      if (context != null && context.mounted) {
        AppToast.warning(context, 'Link is unavailable.');
      }
      return LaunchResult.failed;
    }

    final uri = Uri.tryParse(trimmed);
    if (uri == null) {
      _log('openUrl: invalid URI: "$urlString"');
      if (context != null && context.mounted) {
        AppToast.error(context, 'Invalid link URL.');
      }
      return LaunchResult.failed;
    }

    try {
      _log('openUrl: launching $uri with mode $mode');
      final launched = await _delegate.launch(uri, mode: mode);
      _log('openUrl: result: $launched');
      if (launched) return LaunchResult.opened;

      if (context != null && context.mounted) {
        final l10n = AppLocalizations.of(context);
        AppToast.error(
          context,
          l10n?.openExternalLinkError ?? 'Could not open external link.',
        );
      }
      return LaunchResult.failed;
    } catch (e) {
      _log('openUrl: threw: $e');
      if (context != null && context.mounted) {
        final l10n = AppLocalizations.of(context);
        AppToast.error(
          context,
          l10n?.openExternalLinkError ?? 'Could not open external link.',
        );
      }
      return LaunchResult.failed;
    }
  }
}
