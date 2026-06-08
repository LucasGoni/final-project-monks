import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monk_doc/features/profile/presentation/screens/profile_screen.dart';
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
}

Future<void> _pumpProfile(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1600, 1200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appSessionProvider.overrideWith(_AuthenticatedSessionController.new),
      ],
      child: const MaterialApp(
        home: Scaffold(
          body: ProfileScreen(),
        ),
      ),
    ),
  );

  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets(
    'edit profile dialog keeps email read-only',
    (WidgetTester tester) async {
      await _pumpProfile(tester);

      await tester.tap(find.text('Editar perfil'));
      await tester.pumpAndSettle();

      expect(find.byType(TextField), findsOneWidget);
      expect(
        find.text('Correo electrónico: user@example.com'),
        findsOneWidget,
      );
      expect(find.text('Guardar cambios'), findsOneWidget);
    },
  );
}
