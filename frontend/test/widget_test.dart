import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monk_doc/main.dart';
import 'package:monk_doc/shared/models/app_user.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';

class _AuthenticatedSessionController extends AppSessionController {
  @override
  AppSessionState build() {
    return AppSessionState.initial(isAuthenticated: true).copyWith(
      currentUser: const AppUser(
        id: 'user-1',
        email: 'user@example.com',
        fullName: 'Test User',
        initials: 'TU',
        role: 'editor',
        memberSince: '2025',
      ),
    );
  }

  @override
  Future<void> bootstrapSession() async {}

  @override
  Future<void> logout() async {
    state = AppSessionState.initial(isAuthenticated: false);
  }
}

class _UnauthenticatedSessionController extends AppSessionController {
  @override
  AppSessionState build() {
    return AppSessionState.initial(isAuthenticated: false);
  }

  @override
  Future<void> bootstrapSession() async {}
}

/// Arranca la app en un viewport de escritorio con la sesión deseada.
Future<void> _bootApp(
  WidgetTester tester, {
  required bool authenticated,
}) async {
  tester.view.physicalSize = const Size(1600, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  await tester.pumpWidget(
    ProviderScope(
      overrides: <Override>[
        appSessionProvider.overrideWith(
          authenticated
              ? _AuthenticatedSessionController.new
              : _UnauthenticatedSessionController.new,
        ),
      ],
      child: const MonkDocApp(),
    ),
  );
  await tester.pump(const Duration(milliseconds: 1200));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('MonkDoc app boots to login when there is no session', (
    WidgetTester tester,
  ) async {
    await _bootApp(tester, authenticated: false);

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.text('Bienvenido'), findsOneWidget);
  });

  testWidgets('authenticated app opens dashboard', (WidgetTester tester) async {
    await _bootApp(tester, authenticated: true);

    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('Documentos'), findsOneWidget);
    expect(find.text('Mis documentos'), findsOneWidget);
  });

  testWidgets('sidebar navigates to documents', (WidgetTester tester) async {
    await _bootApp(tester, authenticated: true);

    await tester.tap(find.text('Documentos').first);
    await tester.pumpAndSettle();

    expect(find.text('Documentación'), findsWidgets);
  });

  testWidgets('sidebar navigates to profile', (WidgetTester tester) async {
    await _bootApp(tester, authenticated: true);

    await tester.tap(find.byKey(const Key('profile_avatar_button')));
    await tester.pumpAndSettle();

    expect(find.text('Editar perfil'), findsOneWidget);
  });

  testWidgets('sidebar logout returns to login', (WidgetTester tester) async {
    await _bootApp(tester, authenticated: true);

    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Cerrar sesión'));
    await tester.pumpAndSettle();

    expect(find.text('Bienvenido'), findsOneWidget);
  });

  testWidgets(
    'sidebar still works after opening documents from dashboard card',
    (WidgetTester tester) async {
      await _bootApp(tester, authenticated: true);

      await tester.tap(find.text('Mis documentos'));
      await tester.pumpAndSettle();
      expect(find.text('Documentación'), findsWidgets);

      await tester.tap(find.byKey(const Key('profile_avatar_button')));
      await tester.pumpAndSettle();
      expect(find.text('Editar perfil'), findsOneWidget);
    },
  );

  testWidgets(
    'documents screen buttons still work after opening from dashboard',
    (WidgetTester tester) async {
      await _bootApp(tester, authenticated: true);

      await tester.tap(find.text('Mis documentos'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('+ Documento'));
      await tester.pumpAndSettle();
      expect(find.text('Nuevo documento'), findsOneWidget);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Cancelar'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('+ Carpeta'));
      await tester.pumpAndSettle();
      expect(find.text('Nueva carpeta'), findsWidgets);
    },
  );

  testWidgets(
    'shared documents only shows folder creation action',
    (WidgetTester tester) async {
      await _bootApp(tester, authenticated: true);

      await tester.tap(find.text('Documentos').first);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Compartidos'));
      await tester.pumpAndSettle();

      expect(find.text('+ Carpeta'), findsOneWidget);
      expect(find.text('+ Documento'), findsNothing);
      expect(find.text('Subir .md'), findsNothing);
    },
  );

  testWidgets(
    'logout still works after opening documents from dashboard card',
    (WidgetTester tester) async {
      await _bootApp(tester, authenticated: true);

      await tester.tap(find.text('Mis documentos'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Cerrar sesión'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Cerrar sesión'));
      await tester.pumpAndSettle();

      expect(find.text('Bienvenido'), findsOneWidget);
    },
  );
}
