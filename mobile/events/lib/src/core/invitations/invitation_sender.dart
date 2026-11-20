/// Provider-agnostic interface for sending digital invitations.
/// Implemented by actual communication adapters (e.g. WhatsApp Cloud API, Infobip, Twilio)
/// following Clean Architecture & the external integrations skill.
abstract class InvitationSender {
  Future<InvitationSendResult> sendInvitation({
    required int eventId,
    required int guestId,
    required String recipientPhone,
    required String recipientName,
    required String rsvpUrl,
  });

  Future<BatchInvitationResult> sendBatchInvitations({
    required int eventId,
    required List<int> guestIds,
  });
}

class InvitationSendResult {
  final bool isSuccess;
  final String? messageId;
  final String? error;

  const InvitationSendResult({
    required this.isSuccess,
    this.messageId,
    this.error,
  });
}

class BatchInvitationResult {
  final int totalCount;
  final int sentCount;
  final int failedCount;
  final List<String> errors;

  const BatchInvitationResult({
    required this.totalCount,
    required this.sentCount,
    required this.failedCount,
    this.errors = const [],
  });
}

/// Placeholder implementation until the external communication provider adapter is connected.
class DummyInvitationSender implements InvitationSender {
  const DummyInvitationSender();

  @override
  Future<InvitationSendResult> sendInvitation({
    required int eventId,
    required int guestId,
    required String recipientPhone,
    required String recipientName,
    required String rsvpUrl,
  }) async {
    return const InvitationSendResult(
      isSuccess: false,
      error: 'Direct WhatsApp invitations via GuestFlow will be available in the next release. You can share the event link manually.',
    );
  }

  @override
  Future<BatchInvitationResult> sendBatchInvitations({
    required int eventId,
    required List<int> guestIds,
  }) async {
    return BatchInvitationResult(
      totalCount: guestIds.length,
      sentCount: 0,
      failedCount: guestIds.length,
      errors: const [
        'Direct WhatsApp invitations via GuestFlow will be available in the next release. You can share the event link manually.',
      ],
    );
  }
}
