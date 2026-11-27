import 'package:material_ui/material_ui.dart';
import '../../../guests/presentation/widgets/event_guests_panel.dart';

// Backward compatibility wrapper
class GuestsTabView extends StatelessWidget {
  final int eventId;
  final bool isOwner;
  final VoidCallback? onGuestMetricsChanged;

  const GuestsTabView({
    super.key,
    required this.eventId,
    this.isOwner = true,
    this.onGuestMetricsChanged,
  });

  @override
  Widget build(BuildContext context) {
    return EventGuestsPanel(
      eventId: eventId,
      isOwner: isOwner,
      onGuestMetricsChanged: onGuestMetricsChanged,
    );
  }
}
