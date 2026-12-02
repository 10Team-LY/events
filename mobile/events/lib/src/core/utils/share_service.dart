import 'dart:io';

import 'package:dio/dio.dart';
import 'package:events/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../features/events/data/repositories/events_repository.dart';
import '../../features/invitations/data/invitations_repository.dart';
import '../network/api_constants.dart';
import '../network/dio_client.dart';
import '../sync/outbox_service.dart';
import '../widgets/app_confirmation_dialog.dart';
import '../widgets/app_toast.dart';

typedef ShareXFilesInvoker = Future<ShareResult> Function(
  List<XFile> files, {
  String? text,
  String? subject,
});

/// Handles downloading cached pass-card PNGs, composing server-aligned captions,
/// triggering native share sheets, and marking the pass as sent via OutboxService.
class ShareService {
  final Dio _dio;
  final EventsRepository _eventsRepo;
  final InvitationsRepository _invitationsRepo;
  final OutboxService? _outbox;
  final ShareXFilesInvoker _shareInvoker;
  final Future<Directory> Function() _tempDirProvider;

  ShareService({
    required DioClient dioClient,
    required EventsRepository eventsRepository,
    required InvitationsRepository invitationsRepository,
    OutboxService? outboxService,
    ShareXFilesInvoker? shareInvoker,
    Future<Directory> Function()? tempDirProvider,
  })  : _dio = dioClient.dio,
        _eventsRepo = eventsRepository,
        _invitationsRepo = invitationsRepository,
        _outbox = outboxService,
        _shareInvoker = shareInvoker ??
            ((files, {text, subject}) => SharePlus.instance.share(
                  ShareParams(
                    files: files,
                    text: text,
                    subject: subject,
                  ),
                )),
        _tempDirProvider = tempDirProvider ?? getTemporaryDirectory;

  Future<File> _downloadAndCachePassCard(int eventId, {int? passId}) async {
    final tempDir = await _tempDirProvider();
    final cardsDir = Directory(p.join(tempDir.path, 'pass_cards'));
    if (!cardsDir.existsSync()) {
      cardsDir.createSync(recursive: true);
    }
    final fileName = 'pass_${eventId}_${passId ?? 'default'}.png';
    final target = File(p.join(cardsDir.path, fileName));

    final response = await _dio.get<List<int>>(
      ApiConstants.invitationPassCard(eventId, passId: passId),
      options: Options(responseType: ResponseType.bytes),
    );
    final bytes = response.data;
    if (bytes != null && bytes.isNotEmpty) {
      await target.writeAsBytes(bytes, flush: true);
      return target;
    }
    if (target.existsSync()) {
      return target;
    }
    throw Exception('Failed to download pass card image');
  }

  Future<String> resolveShareCaption({
    required int eventId,
    required String eventTitle,
    required DateTime eventDate,
    String venueName = '',
    String venueAddress = '',
    String lang = 'ar',
    Map<String, dynamic> invitationConfig = const {},
  }) async {
    try {
      final res = await _invitationsRepo.previewMessage(
        eventId: eventId,
        messageLang: (invitationConfig['message_lang']?.toString() ?? lang),
      );
      if (res.text.isNotEmpty) return res.text;
    } catch (_) {
      // Fallback safely to shared local composer
    }
    final local = MessageTemplateComposer.renderLocally(
      category: 'general',
      lang: lang,
      eventTitle: eventTitle,
      date: eventDate,
      venueName: venueName,
      venueAddress: venueAddress,
      fields: invitationConfig['fields'] is Map
          ? Map<String, dynamic>.from(invitationConfig['fields'] as Map)
          : const {},
      customMessageText: invitationConfig['message_text']?.toString(),
    );
    return local.text;
  }

  Future<bool> sharePassCard(
    BuildContext context, {
    required int eventId,
    required int passId,
    required String eventTitle,
    required DateTime eventDate,
    String venueName = '',
    String venueAddress = '',
    Map<String, dynamic> invitationConfig = const {},
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final lang = Localizations.localeOf(context).languageCode;

    final file = await _downloadAndCachePassCard(eventId, passId: passId);
    final caption = await resolveShareCaption(
      eventId: eventId,
      eventTitle: eventTitle,
      eventDate: eventDate,
      venueName: venueName,
      venueAddress: venueAddress,
      lang: lang,
      invitationConfig: invitationConfig,
    );

    final shareRes = await _shareInvoker(
      [XFile(file.path)],
      text: caption,
      subject: eventTitle,
    );

    if (shareRes.status == ShareResultStatus.dismissed) {
      return false;
    }

    if (!context.mounted) return false;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AppConfirmationDialog(
        title: l10n.didYouSendCardTitle,
        message: l10n.didYouSendCardBody,
        confirmLabel: l10n.markAsSentBtn,
        cancelLabel: l10n.notSentYetBtn,
      ),
    );

    if (confirmed == true) {
      OutboxService? activeOutbox = _outbox;
      if (activeOutbox == null && context.mounted) {
        try {
          activeOutbox = context.read<OutboxService>();
        } catch (_) {}
      }
      await _eventsRepo.markPassSent(passId, outbox: activeOutbox);
      if (context.mounted) {
        AppToast.success(context, l10n.passMarkedSentSuccess);
      }
      return true;
    }
    return false;
  }

  Future<File> _downloadAndCacheGuestCard(int eventId, int eventGuestId) async {
    final tempDir = await _tempDirProvider();
    final cardsDir = Directory(p.join(tempDir.path, 'guest_cards'));
    if (!cardsDir.existsSync()) {
      cardsDir.createSync(recursive: true);
    }
    final target = File(
      p.join(cardsDir.path, 'guest_${eventId}_$eventGuestId.png'),
    );
    final bytes = await _invitationsRepo.fetchGuestCardBytes(
      eventId,
      eventGuestId,
    );
    await target.writeAsBytes(bytes, flush: true);
    return target;
  }

  /// Downloads personalized 1080x1620 guest QR card + server-aligned message
  /// so failed-number guests can be shared manually via WhatsApp/native share.
  Future<bool> shareGuestCard(
    BuildContext context, {
    required int eventId,
    required int eventGuestId,
    required String guestName,
    required String eventTitle,
    required DateTime eventDate,
    String venueName = '',
    String venueAddress = '',
    Map<String, dynamic> invitationConfig = const {},
  }) async {
    final lang = Localizations.localeOf(context).languageCode;
    final file = await _downloadAndCacheGuestCard(eventId, eventGuestId);

    String caption;
    try {
      final res = await _invitationsRepo.previewMessage(
        eventId: eventId,
        messageLang: invitationConfig['message_lang']?.toString() ?? lang,
        sampleGuestName: guestName,
      );
      caption = res.text;
    } catch (_) {
      caption = '';
    }
    if (caption.isEmpty) {
      caption = MessageTemplateComposer.renderLocally(
        category: 'general',
        lang: lang,
        eventTitle: eventTitle,
        date: eventDate,
        venueName: venueName,
        venueAddress: venueAddress,
        guestName: guestName,
        fields: invitationConfig['fields'] is Map
            ? Map<String, dynamic>.from(invitationConfig['fields'] as Map)
            : const {},
        customMessageText: invitationConfig['message_text']?.toString(),
      ).text;
    }

    final shareRes = await _shareInvoker(
      [XFile(file.path)],
      text: caption,
      subject: '$eventTitle - $guestName',
    );
    return shareRes.status != ShareResultStatus.dismissed;
  }
}
