import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monk_doc/core/router/app_router.dart';
import 'package:monk_doc/core/theme/app_theme.dart';

void main() {
  runApp(const ProviderScope(child: MonkDocApp()));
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
      routerConfig: router,
    );
  }
}
