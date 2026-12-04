import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';
import 'providers/auth_provider.dart';
import 'ui/screens/admin/admin_shell.dart';
import 'ui/screens/login_screen.dart';
import 'ui/screens/pemilik/pemilik_shell.dart';
import 'ui/screens/petugas/petugas_shell.dart';
import 'ui/screens/splash_screen.dart';

class TembakauIdApp extends StatelessWidget {
  static final GlobalKey<NavigatorState> rootNavigatorKey =
      GlobalKey<NavigatorState>();

  final AuthProvider? authProviderOverride;

  const TembakauIdApp({super.key, this.authProviderOverride});

  @override
  Widget build(BuildContext context) {
    final content = MaterialApp(
      navigatorKey: rootNavigatorKey,
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(),
      home: const _RootGate(),
    );

    if (authProviderOverride != null) {
      return ChangeNotifierProvider<AuthProvider>.value(
        value: authProviderOverride!,
        child: content,
      );
    }

    return ChangeNotifierProvider<AuthProvider>(
      create: (_) => AuthProvider()..initialize(),
      child: content,
    );
  }
}

class _RootGate extends StatelessWidget {
  const _RootGate();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (!auth.isInitialized) {
      return const SplashScreen(key: ValueKey('splash'));
    }

    if (!auth.isAuthenticated) {
      return const LoginScreen(key: ValueKey('login'));
    }

    if (auth.currentUser!.isAdmin) {
      return const AdminShell(key: ValueKey('admin'));
    }

    if (auth.currentUser!.isPemilik) {
      return const PemilikShell(key: ValueKey('pemilik'));
    }

    return const PetugasShell(key: ValueKey('petugas'));
  }
}
