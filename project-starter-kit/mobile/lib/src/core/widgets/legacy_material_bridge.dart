// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy show Material, MaterialType;
import 'package:material_ui/material_ui.dart';

/// Bridges `package:material_ui` themes, localizations, and [Material] ink
/// ancestors to third-party widgets still built on `package:flutter/material.dart`
/// (such as `flutter_form_builder`, `pinput`, `cherry_toast`, and `introduction_screen`).
class LegacyMaterialBridge extends StatelessWidget {
  final Widget child;

  const LegacyMaterialBridge({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    // ignore: deprecated_member_use
    return MaterialUiCompatibilityBridge(
      // ignore: deprecated_member_use
      child: legacy.Material(type: legacy.MaterialType.transparency, child: child),
    );
  }
}
