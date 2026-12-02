import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';

/// A lightweight, declarative gate widget to conditionally render UI elements
/// based on the user's role (e.g. 'owner' vs 'staff') or specific permissions.
class RoleGate extends StatelessWidget {
  final Widget child;
  final Widget? fallback;
  final bool requireOwner;
  final String? requiredRole;
  final String? requiredPermission;

  const RoleGate({
    super.key,
    required this.child,
    this.fallback,
    this.requireOwner = false,
    this.requiredRole,
    this.requiredPermission,
  });

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider?>(context);
    if (authProvider == null) {
      return fallback ?? const SizedBox.shrink();
    }

    // 1. Check Owner requirement
    if (requireOwner && !authProvider.isOwner) {
      return fallback ?? const SizedBox.shrink();
    }

    // 2. Check specific role requirement
    if (requiredRole != null &&
        authProvider.role?.toLowerCase() != requiredRole!.toLowerCase()) {
      return fallback ?? const SizedBox.shrink();
    }

    // 3. Check specific permission requirement
    if (requiredPermission != null &&
        !authProvider.hasPermission(requiredPermission!)) {
      return fallback ?? const SizedBox.shrink();
    }

    return child;
  }
}
