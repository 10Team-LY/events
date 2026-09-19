import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/utils/secure_storage_service.dart';
import '../../../core/widgets/app_toast.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final l10n = AppLocalizations.of(context)!;
    
    // We provide a fallback title if the l10n doesn't have it yet during hot-reload
    final homeTitle = l10n.homeTitle;

    return Scaffold(
      appBar: AppBar(
        title: Text(homeTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: l10n.logoutTooltip,
            onPressed: () {
              authProvider.logout();
            },
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    children: [
                      Icon(
                        Icons.check_circle,
                        size: 64,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        '${l10n.roleLabel}: ${authProvider.role ?? "Unknown"}',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${l10n.tenantLabel}: ${authProvider.tenantSlug ?? "Unknown"}',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: () async {
                  try {
                    final dioClient = DioClient.getInstance(
                      SecureStorageService(),
                      () => authProvider.logout(),
                    );
                    
                    // Testing any protected endpoint
                    final response = await dioClient.dio.get('protected/test/');
                    
                    if (context.mounted) {
                      AppToast.info(context, 'Response: ${response.statusCode} - ${response.data}');
                    }
                  } catch (e) {
                    if (context.mounted) {
                      AppToast.error(context, 'API Error: $e');
                    }
                  }
                },
                icon: const Icon(Icons.network_check),
                label: Text(l10n.testApiCallBtn),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
