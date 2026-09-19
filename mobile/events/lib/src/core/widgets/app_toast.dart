import 'package:flutter/material.dart';
import 'package:cherry_toast/cherry_toast.dart';
import 'package:cherry_toast/resources/arrays.dart';
import '../../../../l10n/app_localizations.dart';

/// AppToast wrapper for consistent alerts across the app.
///
/// Usage:
/// AppToast.success(context, AppLocalizations.of(context)!.successMessage);
/// AppToast.error(context, AppLocalizations.of(context)!.errorMessage);
/// AppToast.warning(context, AppLocalizations.of(context)!.warningMessage);
/// AppToast.info(context, AppLocalizations.of(context)!.infoMessage);
///
class AppToast {
  static void success(BuildContext context, String message) {
    _show(
      context: context,
      message: message,
      variant: _ToastVariant.success,
      duration: const Duration(seconds: 3),
    );
  }

  static void error(BuildContext context, String message) {
    _show(
      context: context,
      message: message,
      variant: _ToastVariant.error,
      duration: const Duration(seconds: 4),
    );
  }

  static void warning(BuildContext context, String message) {
    _show(
      context: context,
      message: message,
      variant: _ToastVariant.warning,
      duration: const Duration(seconds: 4),
    );
  }

  static void info(BuildContext context, String message) {
    _show(
      context: context,
      message: message,
      variant: _ToastVariant.info,
      duration: const Duration(seconds: 3),
    );
  }

  static void _show({
    required BuildContext context,
    required String message,
    required _ToastVariant variant,
    required Duration duration,
  }) {
    final messageWidget = Text(message);
    final localizations = AppLocalizations.of(context)!;
    
    CherryToast toast;
    
    switch (variant) {
      case _ToastVariant.success:
        toast = CherryToast.success(
          title: Text(localizations.toastSuccess),
          description: messageWidget,
          toastPosition: Position.top,
          animationType: AnimationType.fromTop,
          toastDuration: duration,
        );
        break;
      case _ToastVariant.error:
        toast = CherryToast.error(
          title: Text(localizations.toastError),
          description: messageWidget,
          toastPosition: Position.top,
          animationType: AnimationType.fromTop,
          toastDuration: duration,
        );
        break;
      case _ToastVariant.warning:
        toast = CherryToast.warning(
          title: Text(localizations.toastWarning),
          description: messageWidget,
          toastPosition: Position.top,
          animationType: AnimationType.fromTop,
          toastDuration: duration,
        );
        break;
      case _ToastVariant.info:
        toast = CherryToast.info(
          title: Text(localizations.toastInfo),
          description: messageWidget,
          toastPosition: Position.top,
          animationType: AnimationType.fromTop,
          toastDuration: duration,
        );
        break;
    }

    toast.show(context);
  }
}

enum _ToastVariant { success, error, warning, info }
