import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';

/// Generates sharp runtime PNG bitmaps for MapLibre symbol pins.
/// Using Canvas ensures no missing asset files and perfect resolution on all display densities.
class MapPinBitmapGenerator {
  static const String pinAmber = 'venue_pin_amber';
  static const String pinSelected = 'venue_pin_selected';
  static const String pinArchived = 'venue_pin_archived';
  static const String pinUpcoming = 'venue_pin_upcoming';
  static const String pinUpcomingSelected = 'venue_pin_upcoming_selected';
  static const String pinLive = 'venue_pin_live';
  static const String pinLiveSelected = 'venue_pin_live_selected';

  static const Color successGreen = Color(
    0xFF10B981,
  ); // Emerald / Success Green

  /// Generates the Uint8List PNG bytes for a given pin type.
  static Future<Uint8List> generatePinPng({
    required Color primaryColor,
    Color strokeColor = Colors.white,
    Color innerColor = Colors.white,
    bool isSelected = false,
    bool hasGreenBadge = false,
    bool isLive = false,
    Color badgeColor = successGreen,
    double width = 56.0,
    double height = 72.0,
    double pixelRatio = 2.5,
  }) async {
    final pictureRecorder = ui.PictureRecorder();
    final canvas = Canvas(pictureRecorder);

    final physicalWidth = width * pixelRatio;
    final physicalHeight = height * pixelRatio;
    canvas.scale(pixelRatio, pixelRatio);

    final tipX = width / 2.0;
    final tipY = height - 4.0;
    final headRadius = width * 0.42;
    final headCenterY = headRadius + 4.0;

    // Drop shadow
    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.25)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(tipX, tipY + 1.0),
        width: width * 0.45,
        height: 6.0,
      ),
      shadowPaint,
    );

    // Live outer glow ring
    if (isLive) {
      final liveRingPaint = Paint()
        ..color = badgeColor.withValues(alpha: 0.50)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.0;
      canvas.drawCircle(
        Offset(tipX, headCenterY),
        headRadius + 6.0,
        liveRingPaint,
      );
    }

    // Selected outer pulse ring
    if (isSelected) {
      final ringPaint = Paint()
        ..color = primaryColor.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.0;
      canvas.drawCircle(Offset(tipX, headCenterY), headRadius + 4.0, ringPaint);
    }

    // Teardrop Pin Path
    final pinPath = Path();
    pinPath.moveTo(tipX, headCenterY - headRadius);
    pinPath.arcToPoint(
      Offset(tipX + headRadius, headCenterY),
      radius: Radius.circular(headRadius),
      clockwise: true,
    );
    pinPath.quadraticBezierTo(
      tipX + headRadius * 0.85,
      headCenterY + headRadius * 0.9,
      tipX,
      tipY,
    );
    pinPath.quadraticBezierTo(
      tipX - headRadius * 0.85,
      headCenterY + headRadius * 0.9,
      tipX - headRadius,
      headCenterY,
    );
    pinPath.arcToPoint(
      Offset(tipX, headCenterY - headRadius),
      radius: Radius.circular(headRadius),
      clockwise: true,
    );
    pinPath.close();

    // Fill pin body
    final fillPaint = Paint()
      ..color = primaryColor
      ..style = PaintingStyle.fill;
    canvas.drawPath(pinPath, fillPaint);

    // Stroke border
    final strokePaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(pinPath, strokePaint);

    // Inner White Dot / Circle
    final innerCirclePaint = Paint()
      ..color = innerColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
      Offset(tipX, headCenterY),
      headRadius * 0.45,
      innerCirclePaint,
    );

    // Inner primary accent dot
    final innerAccentPaint = Paint()
      ..color = primaryColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
      Offset(tipX, headCenterY),
      headRadius * 0.22,
      innerAccentPaint,
    );

    // Event state indicator badge (top right of pin head)
    if (hasGreenBadge || isLive) {
      final badgeCenterX = tipX + headRadius * 0.72;
      final badgeCenterY = headCenterY - headRadius * 0.65;
      final badgeRadius = headRadius * 0.38;

      // Badge shadow
      final badgeShadow = Paint()
        ..color = Colors.black.withValues(alpha: 0.3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.0);
      canvas.drawCircle(
        Offset(badgeCenterX, badgeCenterY + 1.0),
        badgeRadius,
        badgeShadow,
      );

      // Badge white border
      final badgeBorder = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill;
      canvas.drawCircle(
        Offset(badgeCenterX, badgeCenterY),
        badgeRadius + 2.0,
        badgeBorder,
      );

      // Badge green fill
      final badgeFill = Paint()
        ..color = badgeColor
        ..style = PaintingStyle.fill;
      canvas.drawCircle(
        Offset(badgeCenterX, badgeCenterY),
        badgeRadius,
        badgeFill,
      );

      // If live, draw white pulse dot inside badge
      if (isLive) {
        final liveDot = Paint()
          ..color = Colors.white
          ..style = PaintingStyle.fill;
        canvas.drawCircle(
          Offset(badgeCenterX, badgeCenterY),
          badgeRadius * 0.45,
          liveDot,
        );
      }
    }

    final picture = pictureRecorder.endRecording();
    final image = await picture.toImage(
      physicalWidth.toInt(),
      physicalHeight.toInt(),
    );
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData!.buffer.asUint8List();
  }

  static Map<String, Uint8List>? _cachedPinBitmaps;

  /// Registers all standard venue pin images with the given MapLibre controller.
  static Future<void> registerAllPinBitmaps(dynamic mapController) async {
    try {
      if (_cachedPinBitmaps == null) {
        final pinByteList = await Future.wait([
          // 0. Amber (None)
          generatePinPng(
            primaryColor: const Color(0xFFF59E0B),
            strokeColor: Colors.white,
            innerColor: Colors.white,
            isSelected: false,
          ),
          // 1. Upcoming (Amber with Green Badge)
          generatePinPng(
            primaryColor: const Color(0xFFF59E0B),
            strokeColor: Colors.white,
            innerColor: Colors.white,
            isSelected: false,
            hasGreenBadge: true,
          ),
          // 2. Live (Amber with Green Badge and Glow Ring)
          generatePinPng(
            primaryColor: const Color(0xFFF59E0B),
            strokeColor: Colors.white,
            innerColor: Colors.white,
            isSelected: false,
            hasGreenBadge: true,
            isLive: true,
          ),
          // 3. Selected (Violet - None)
          generatePinPng(
            primaryColor: const Color(0xFF7C3AED),
            strokeColor: Colors.white,
            innerColor: Colors.white,
            isSelected: true,
          ),
          // 4. Selected Upcoming (Violet with Green Badge)
          generatePinPng(
            primaryColor: const Color(0xFF7C3AED),
            strokeColor: Colors.white,
            innerColor: Colors.white,
            isSelected: true,
            hasGreenBadge: true,
          ),
          // 5. Selected Live (Violet with Green Badge and Glow Ring)
          generatePinPng(
            primaryColor: const Color(0xFF7C3AED),
            strokeColor: Colors.white,
            innerColor: Colors.white,
            isSelected: true,
            hasGreenBadge: true,
            isLive: true,
          ),
          // 6. Archived (Slate Gray)
          generatePinPng(
            primaryColor: const Color(0xFF64748B),
            strokeColor: Colors.white,
            innerColor: Colors.white,
            isSelected: false,
          ),
        ]);

        _cachedPinBitmaps = {
          pinAmber: pinByteList[0],
          pinUpcoming: pinByteList[1],
          pinLive: pinByteList[2],
          pinSelected: pinByteList[3],
          pinUpcomingSelected: pinByteList[4],
          pinLiveSelected: pinByteList[5],
          pinArchived: pinByteList[6],
        };
      }

      for (final entry in _cachedPinBitmaps!.entries) {
        try {
          await mapController.addImage(entry.key, entry.value);
        } catch (e) {
          debugPrint(
            '[MapPinBitmapGenerator] Warning adding image ${entry.key}: $e',
          );
        }
      }
    } catch (e) {
      debugPrint('[MapPinBitmapGenerator] Warning registering pin bitmaps: $e');
    }
  }
}
