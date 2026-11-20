import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../theme/app_colors.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_toast.dart';
import '../api_constants.dart';
import '../api_error_parser.dart';
import 'action_policy.dart';
import 'connectivity_monitor.dart';

/// Centralized action-time connectivity gate.
/// Enforces action policies at execution time with zero unnecessary network calls or polling,
/// protecting user input and presenting non-blocking [AppToast] notifications.
class ConnectivityGate {
  ConnectivityGate._();

  /// Evaluates whether [action] is allowed to execute based on its [ActionPolicy]
  /// and the current OS-level [ConnectivityMonitor] state.
  ///
  /// - [ActionPolicy.offlineCapable]: Allowed immediately with 0 network calls.
  /// - [ActionPolicy.onlineOnly]:
  ///   - If OS reports internet available: returns `true`.
  ///   - If OS reports offline: displays non-blocking [AppToast.noInternet] warning,
  ///     preserves user form state and screen, and returns `false`.
  /// - [ActionPolicy.promptOffline]:
  ///   - If online: returns `true`.
  ///   - If offline: displays [AppToast.offlineSaved] notice and returns `true` for local outbox storage.
  static Future<bool> ensureActionAllowed(
    BuildContext context, {
    required AppAction action,
    ConnectivityMonitor? monitorOverride,
  }) async {
    final policy = action.policy;

    // 1. Offline-capable actions execute immediately with 0 network calls
    if (policy == ActionPolicy.offlineCapable) {
      return true;
    }

    final monitor = monitorOverride ?? Provider.of<ConnectivityMonitor>(context, listen: false);

    // 2. Online-only actions
    if (policy == ActionPolicy.onlineOnly) {
      if (monitor.isOnline) {
        return true;
      }

      // Offline: Show non-blocking toast warning and preserve form state
      AppToast.noInternet(context);
      return false;
    }

    // 3. Prompt/Offline-first actions
    if (policy == ActionPolicy.promptOffline) {
      if (monitor.isOnline) {
        return true;
      }

      // Offline: Allow local write with small confirmation toast
      AppToast.offlineSaved(context);
      return true;
    }

    return false;
  }

  /// Executes a user action request with bounded timeout, automatic server unreachability handling,
  /// non-blocking [AppToast] feedback, and complete preservation of caller screen/form state.
  static Future<T?> runAction<T>(
    BuildContext context, {
    required Future<T> Function() onRequest,
    AppAction? action,
    Duration? timeout,
    void Function(T result)? onSuccess,
    void Function(Object error)? onError,
  }) async {
    if (action != null) {
      final allowed = await ensureActionAllowed(context, action: action);
      if (!allowed) return null;
    }

    final effectiveTimeout = timeout ?? ApiConstants.interactiveActionTimeout;

    try {
      final result = await onRequest().timeout(
        effectiveTimeout,
        onTimeout: () => throw TimeoutException(
          'User action timed out after ${effectiveTimeout.inSeconds} seconds',
        ),
      );
      if (context.mounted && onSuccess != null) {
        onSuccess(result);
      }
      return result;
    } on TimeoutException catch (e) {
      if (context.mounted) {
        AppToast.requestTimeout(context);
      }
      if (onError != null) onError(e);
      return null;
    } on DioException catch (e) {
      if (context.mounted) {
        if (e.type == DioExceptionType.connectionError ||
            e.type == DioExceptionType.connectionTimeout ||
            e.type == DioExceptionType.sendTimeout ||
            e.type == DioExceptionType.receiveTimeout) {
          AppToast.serverUnreachable(context);
        } else {
          final msg = ApiErrorParser.parse(e);
          AppToast.error(context, msg);
        }
      }
      if (onError != null) onError(e);
      return null;
    } catch (e) {
      if (context.mounted) {
        final msg = ApiErrorParser.parse(e);
        AppToast.error(context, msg);
      }
      if (onError != null) onError(e);
      return null;
    }
  }
}

/// A specialized button widget that binds to [ConnectivityGate] and [ActionPolicy].
///
/// If offline, renders a subtle warning badge while preserving tap interactions
/// to trigger a non-blocking [AppToast.noInternet] warning instead of disabling the button.
class OnlineOnlyButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final AppAction action;
  final IconData? icon;
  final AppButtonVariant variant;
  final bool isLoading;
  final bool isFullWidth;
  final double? borderRadius;
  final double height;

  const OnlineOnlyButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.action = AppAction.createEvent,
    this.icon,
    this.variant = AppButtonVariant.primary,
    this.isLoading = false,
    this.isFullWidth = true,
    this.borderRadius,
    this.height = 54.0,
  });

  @override
  Widget build(BuildContext context) {
    final monitor = Provider.of<ConnectivityMonitor>(context);
    final isOnline = monitor.isOnline;
    final colors = context.colors;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        AppButton(
          label: label,
          icon: icon,
          isLoading: isLoading,
          variant: variant,
          isFullWidth: isFullWidth,
          borderRadius: borderRadius,
          height: height,
          onPressed: () async {
            final allowed = await ConnectivityGate.ensureActionAllowed(
              context,
              action: action,
              monitorOverride: monitor,
            );
            if (allowed) {
              onPressed();
            }
          },
        ),
        if (!isOnline)
          PositionedDirectional(
            top: -4,
            end: -4,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: colors.warning,
                shape: BoxShape.circle,
                border: Border.all(
                  color: colors.surface,
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: colors.scrim.withValues(alpha: 0.15),
                    blurRadius: 4,
                  ),
                ],
              ),
              child: const Icon(
                Icons.cloud_off_rounded,
                size: 12,
                color: Colors.white,
              ),
            ),
          ),
      ],
    );
  }
}
