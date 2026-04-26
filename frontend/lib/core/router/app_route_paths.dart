/// Expone los paths centralizados usados por GoRouter.
abstract final class AppRoutePaths {
  static const splash = '/';
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';
  static const emailVerification = '/email-verification';
  static const dashboard = '/dashboard';
  static const documentsExplorer = '/documents';
  static const documentDetail = '/documents/:documentId';
  static const documentEditor = '/documents/:documentId/editor';
  static const versionsHistory = '/documents/:documentId/versions';
  static const versionsCompare = '/documents/:documentId/versions/compare';
  static const versionsRestore = '/documents/:documentId/versions/restore';
  static const reviewRequests = '/review';
  static const reviewDetail = '/review/:reviewId';
  static const search = '/search';
  static const profile = '/profile';
  static const rolesPermissions = '/roles';
  static const settings = '/settings';
}
