import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monk_doc/firebase_options.dart';
import 'package:monk_doc/core/notifications/app_notification_host.dart';
import 'package:monk_doc/core/router/app_router.dart';
import 'package:monk_doc/core/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const ProviderScope(child: MonkDocApp()))  ;
} 

/// Configura la aplicación principal con tema y router centralizado.
class MonkDocApp extends ConsumerWidget {
  const MonkDocApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'MonkDoc',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      builder: (context, child) {
        return AppNotificationHost(child: child ?? const SizedBox.shrink());
      },
      routerConfig: router,
    );
  }
}
