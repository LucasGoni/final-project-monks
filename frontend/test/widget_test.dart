import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monk_doc/main.dart';

Future<void> _bootApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1600, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  await tester.pumpWidget(const ProviderScope(child: MonkDocApp()));
  await tester.pump(const Duration(milliseconds: 2000));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('MonkDoc app boots', (WidgetTester tester) async {
    await _bootApp(tester);

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.text('Documentos'), findsOneWidget);
  });

  testWidgets('sidebar navigates to documents', (WidgetTester tester) async {
    await _bootApp(tester);

    await tester.tap(find.text('Documentos').first);
    await tester.pumpAndSettle();

    expect(find.text('Documentación'), findsWidgets);
  });

  testWidgets('sidebar navigates to profile', (WidgetTester tester) async {
    await _bootApp(tester);

    await tester.tap(find.text('Perfil').first);
    await tester.pumpAndSettle();

    expect(find.text('Editar perfil'), findsOneWidget);
  });

  testWidgets('sidebar logout returns to login', (WidgetTester tester) async {
    await _bootApp(tester);

    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Cerrar sesión'));
    await tester.pumpAndSettle();

    expect(find.text('Bienvenido de nuevo'), findsOneWidget);
  });

  testWidgets(
    'sidebar still works after opening documents from dashboard card',
    (WidgetTester tester) async {
      await _bootApp(tester);

      await tester.tap(find.text('Mis documentos'));
      await tester.pumpAndSettle();
      expect(find.text('Documentación'), findsWidgets);

      await tester.tap(find.text('Perfil').first);
      await tester.pumpAndSettle();
      expect(find.text('Editar perfil'), findsOneWidget);
    },
  );

  testWidgets(
    'documents screen buttons still work after opening from dashboard',
    (WidgetTester tester) async {
      await _bootApp(tester);

      await tester.tap(find.text('Mis documentos'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('+ Nuevo'));
      await tester.pumpAndSettle();
      expect(find.text('Nuevo documento'), findsOneWidget);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Cancelar'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('+ Nueva carpeta'));
      await tester.pumpAndSettle();
      expect(find.text('Nueva carpeta'), findsWidgets);
    },
  );

  testWidgets(
    'logout still works after opening documents from dashboard card',
    (WidgetTester tester) async {
      await _bootApp(tester);

      await tester.tap(find.text('Mis documentos'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Cerrar sesión'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Cerrar sesión'));
      await tester.pumpAndSettle();

      expect(find.text('Bienvenido de nuevo'), findsOneWidget);
    },
  );
}
