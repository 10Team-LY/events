import 'package:flutter/material.dart';

/// A wrapper widget that ensures the correct [Directionality] is applied 
/// based on the current [Locale]. This acts as a safety net for overlays, 
/// dialogs, or custom components that might not inherit directionality correctly.
class AppDirectionality extends StatelessWidget {
  final Widget child;

  const AppDirectionality({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    // Read the locale from the Localizations widget provided by MaterialApp
    final locale = Localizations.localeOf(context);
    
    final textDirection = locale.languageCode == 'ar' 
        ? TextDirection.rtl 
        : TextDirection.ltr;

    return Directionality(
      textDirection: textDirection,
      child: child,
    );
  }
}
