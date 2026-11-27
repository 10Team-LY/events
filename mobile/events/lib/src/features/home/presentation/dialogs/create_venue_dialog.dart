import 'package:material_ui/material_ui.dart';

import '../../../venues/presentation/screens/venue_form_screen.dart';
import '../../data/models/venue_model.dart';

/// Single source of truth delegate for creating a new Venue / Hall.
/// Delegates directly to [VenueFormScreen.push], avoiding duplicated forms or dialogs.
class CreateVenueDialog {
  /// Opens the unified [VenueFormScreen] and returns the newly created [VenueModel], or null if cancelled.
  static Future<VenueModel?> show(BuildContext context) {
    return VenueFormScreen.push(context);
  }
}
