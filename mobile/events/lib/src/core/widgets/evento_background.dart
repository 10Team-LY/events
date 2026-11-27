import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

class EventoBackground extends StatelessWidget {
  final Widget child;

  const EventoBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF0F172A) : Colors.white;

    final pinkColors = isDark
        ? [const Color(0xFF4C1D95), const Color(0x004C1D95)]
        : [const Color(0xFFFFCCD5), const Color(0x00FFCCD5)];

    final blueColors = isDark
        ? [const Color(0xFF0369A1), const Color(0x000369A1)]
        : [const Color(0xFFBAE6FD), const Color(0x00BAE6FD)];

    final peachColors = isDark
        ? [
            const Color(0xFF831843),
            const Color(0xFF581C87),
            const Color(0x00831843),
          ]
        : [
            const Color(0xFFFFE4A0),
            const Color(0xFFFFC5B2),
            const Color(0x00FFE4A0),
          ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      ),
      child: Container(
        color: bgColor,
        child: Stack(
          children: [
            // 1. Top-Left Soft Pink / Rose Blob
            Positioned(
              top: -70,
              left: -80,
              child: Container(
                width: 320,
                height: 320,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: pinkColors),
                ),
              ),
            ),

            // 2. Top-Left / Center Sky Blue Accent Blob
            Positioned(
              top: -40,
              left: 60,
              child: Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: blueColors),
                ),
              ),
            ),

            // 3. Bottom-Right Warm Peach / Yellow Accent Blob
            Positioned(
              bottom: -90,
              right: -60,
              child: Container(
                width: 340,
                height: 340,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: peachColors,
                    stops: [0.0, 0.45, 1.0],
                  ),
                ),
              ),
            ),

            // 4. Heavy Blur Filter to blend everything seamlessly
            Positioned.fill(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 80.0, sigmaY: 80.0),
                child: const SizedBox.expand(),
              ),
            ),

            Positioned.fill(child: child),
          ],
        ),
      ),
    );
  }
}
