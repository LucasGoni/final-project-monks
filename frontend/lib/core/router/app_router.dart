import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:monk_doc/core/layout/app_shell.dart';
import 'package:monk_doc/core/router/app_route_names.dart';
import 'package:monk_doc/core/router/app_route_paths.dart';
import 'package:monk_doc/core/utils/query_state_parser.dart';
import 'package:monk_doc/features/auth/presentation/screens/email_verification_screen.dart';
import 'package:monk_doc/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:monk_doc/features/auth/presentation/screens/login_screen.dart';
import 'package:monk_doc/features/auth/presentation/screens/register_screen.dart';
import 'package:monk_doc/features/auth/presentation/screens/splash_screen.dart';
import 'package:monk_doc/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:monk_doc/features/documents/presentation/screens/document_detail_screen.dart';
import 'package:monk_doc/features/documents/presentation/screens/documents_explorer_screen.dart';
import 'package:monk_doc/features/editor/presentation/screens/document_editor_screen.dart';
import 'package:monk_doc/features/profile/presentation/screens/profile_screen.dart';
import 'package:monk_doc/features/review/presentation/screens/review_detail_screen.dart';
import 'package:monk_doc/features/review/presentation/screens/review_requests_screen.dart';
import 'package:monk_doc/features/roles_permissions/presentation/screens/roles_permissions_screen.dart';
import 'package:monk_doc/features/search/presentation/screens/search_screen.dart';
import 'package:monk_doc/features/settings/presentation/screens/settings_screen.dart';
import 'package:monk_doc/features/versions/presentation/screens/compare_versions_screen.dart';
import 'package:monk_doc/features/versions/presentation/screens/restore_version_screen.dart';
import 'package:monk_doc/features/versions/presentation/screens/version_history_screen.dart';
import 'package:monk_doc/shared/providers/app_providers.dart';

/// Expone la configuración central del router declarativo.
final appRouterProvider = Provider<GoRouter>((ref) {
  final isAuthenticated = ref.watch(
    appSessionProvider.select((state) => state.isAuthenticated),
  );

  return GoRouter(
    initialLocation: AppRoutePaths.splash,
    redirect: (context, state) {
      final isAuthRoute = <String>{
        AppRoutePaths.splash,
        AppRoutePaths.login,
        AppRoutePaths.register,
        AppRoutePaths.forgotPassword,
        AppRoutePaths.emailVerification,
      }.contains(state.matchedLocation);

      if (!isAuthenticated && !isAuthRoute) {
        return AppRoutePaths.login;
      }

      if (isAuthenticated &&
          (state.matchedLocation == AppRoutePaths.login ||
              state.matchedLocation == AppRoutePaths.register ||
              state.matchedLocation == AppRoutePaths.forgotPassword ||
              state.matchedLocation == AppRoutePaths.emailVerification)) {
        return AppRoutePaths.dashboard;
      }

      return null;
    },
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutePaths.splash,
        name: AppRouteNames.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.login,
        name: AppRouteNames.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.register,
        name: AppRouteNames.register,
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.forgotPassword,
        name: AppRouteNames.forgotPassword,
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.emailVerification,
        name: AppRouteNames.emailVerification,
        builder: (context, state) {
          final mode = state.uri.queryParameters['mode'];
          if (mode == 'registered') {
            return const EmailVerificationScreen(
              title: 'Felicitaciones, te registraste con éxito',
              message:
                  'Tu cuenta de MonkDoc ya fue creada.\nAhora podés iniciar sesión con tu email y contraseña.',
              buttonLabel: 'Ir a login',
            );
          }

          return const EmailVerificationScreen(
            title: 'Revisá tu correo',
            message:
                'Te enviamos un enlace para restablecer tu contraseña.\nRevisá tu bandeja de entrada.',
          );
        },
      ),
      ShellRoute(
        builder: (context, state, child) => AppShell(child: child),
        routes: <RouteBase>[
          GoRoute(
            path: AppRoutePaths.dashboard,
            name: AppRouteNames.dashboard,
            builder: (context, state) => DashboardScreen(
              variant: parseUiStateVariant(state.uri.queryParameters['state']),
            ),
          ),
          GoRoute(
            path: AppRoutePaths.documentsExplorer,
            name: AppRouteNames.documentsExplorer,
            builder: (context, state) => DocumentsExplorerScreen(
              variant: parseUiStateVariant(state.uri.queryParameters['state']),
            ),
          ),
          GoRoute(
            path: AppRoutePaths.documentDetail,
            name: AppRouteNames.documentDetail,
            builder: (context, state) => DocumentDetailScreen(
              documentId: state.pathParameters['documentId']!,
              variant: parseUiStateVariant(state.uri.queryParameters['state']),
            ),
          ),
          GoRoute(
            path: AppRoutePaths.documentEditor,
            name: AppRouteNames.documentEditor,
            builder: (context, state) => DocumentEditorScreen(
              documentId: state.pathParameters['documentId']!,
              variant: parseUiStateVariant(state.uri.queryParameters['state']),
            ),
          ),
          GoRoute(
            path: AppRoutePaths.versionsHistory,
            name: AppRouteNames.versionsHistory,
            builder: (context, state) => VersionHistoryScreen(
              documentId: state.pathParameters['documentId']!,
              variant: parseUiStateVariant(state.uri.queryParameters['state']),
            ),
          ),
          GoRoute(
            path: AppRoutePaths.versionsCompare,
            name: AppRouteNames.versionsCompare,
            builder: (context, state) => CompareVersionsScreen(
              documentId: state.pathParameters['documentId']!,
              variant: parseUiStateVariant(state.uri.queryParameters['state']),
              leftVersion: state.uri.queryParameters['left'] ?? 'v4',
              rightVersion: state.uri.queryParameters['right'] ?? 'v3',
            ),
          ),
          GoRoute(
            path: AppRoutePaths.versionsRestore,
            name: AppRouteNames.versionsRestore,
            builder: (context, state) => RestoreVersionScreen(
              documentId: state.pathParameters['documentId']!,
              versionId: state.uri.queryParameters['version'] ?? 'v3',
            ),
          ),
          GoRoute(
            path: AppRoutePaths.reviewRequests,
            name: AppRouteNames.reviewRequests,
            builder: (context, state) => ReviewRequestsScreen(
              variant: parseUiStateVariant(state.uri.queryParameters['state']),
            ),
          ),
          GoRoute(
            path: AppRoutePaths.reviewDetail,
            name: AppRouteNames.reviewDetail,
            builder: (context, state) => ReviewDetailScreen(
              reviewId: state.pathParameters['reviewId']!,
              variant: parseUiStateVariant(state.uri.queryParameters['state']),
            ),
          ),
          GoRoute(
            path: AppRoutePaths.search,
            name: AppRouteNames.search,
            builder: (context, state) => SearchScreen(
              variant: parseUiStateVariant(state.uri.queryParameters['state']),
            ),
          ),
          GoRoute(
            path: AppRoutePaths.profile,
            name: AppRouteNames.profile,
            builder: (context, state) => ProfileScreen(
              variant: parseUiStateVariant(state.uri.queryParameters['state']),
            ),
          ),
          GoRoute(
            path: AppRoutePaths.rolesPermissions,
            name: AppRouteNames.rolesPermissions,
            builder: (context, state) => RolesPermissionsScreen(
              variant: parseUiStateVariant(state.uri.queryParameters['state']),
            ),
          ),
          GoRoute(
            path: AppRoutePaths.settings,
            name: AppRouteNames.settings,
            builder: (context, state) => SettingsScreen(
              variant: parseUiStateVariant(state.uri.queryParameters['state']),
            ),
          ),
        ],
      ),
    ],
  );
});
