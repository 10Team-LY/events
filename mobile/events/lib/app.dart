import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'l10n/app_localizations.dart';
import 'src/core/providers/locale_provider.dart';
import 'src/core/providers/theme_provider.dart';
import 'src/core/theme/app_theme.dart';
import 'src/core/widgets/app_directionality.dart';
import 'src/core/providers/auth_provider.dart';
import 'src/routing/app_router.dart';

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late final AuthProvider _authProvider;

  @override
  void initState() {
    super.initState();
    _authProvider = AuthProvider()..checkAuthStatus();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => LocaleProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider.value(value: _authProvider),
      ],
      child: Builder(
        builder: (context) {
          return MaterialApp.router(
        onGenerateTitle: (context) {
          return AppLocalizations.of(context)?.appTitle ?? 'فعاليات';
        },
        debugShowCheckedModeBanner: false,
        locale: context.watch<LocaleProvider>().locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: context.watch<ThemeProvider>().themeMode,
        routerConfig: AppRouter.createRouter(_authProvider),
        builder: (context, child) {
          return AppDirectionality(
            child: child ?? const SizedBox(),
          );
        },
      );
    }
    ),
    );
  }
}
