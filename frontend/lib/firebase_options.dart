import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Expone las opciones de inicialización de Firebase para MonkDoc.
abstract final class DefaultFirebaseOptions {
  /// Devuelve la configuración apropiada según la plataforma actual.
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }

    throw UnsupportedError(
      'DefaultFirebaseOptions no está configurado para esta plataforma.',
    );
  }

  static FirebaseOptions get web => FirebaseOptions(
    apiKey: _requiredConfig('FIREBASE_WEB_API_KEY', _firebaseWebApiKey),
    appId: _requiredConfig('FIREBASE_WEB_APP_ID', _firebaseWebAppId),
    messagingSenderId: _requiredConfig(
      'FIREBASE_WEB_MESSAGING_SENDER_ID',
      _firebaseWebMessagingSenderId,
    ),
    projectId: _requiredConfig(
      'FIREBASE_WEB_PROJECT_ID',
      _firebaseWebProjectId,
    ),
    authDomain: _requiredConfig(
      'FIREBASE_WEB_AUTH_DOMAIN',
      _firebaseWebAuthDomain,
    ),
    storageBucket: _requiredConfig(
      'FIREBASE_WEB_STORAGE_BUCKET',
      _firebaseWebStorageBucket,
    ),
    measurementId: _requiredConfig(
      'FIREBASE_WEB_MEASUREMENT_ID',
      _firebaseWebMeasurementId,
    ),
  );

  static const _firebaseWebApiKey = String.fromEnvironment(
    'FIREBASE_WEB_API_KEY',
  );
  static const _firebaseWebAppId = String.fromEnvironment(
    'FIREBASE_WEB_APP_ID',
  );
  static const _firebaseWebMessagingSenderId = String.fromEnvironment(
    'FIREBASE_WEB_MESSAGING_SENDER_ID',
  );
  static const _firebaseWebProjectId = String.fromEnvironment(
    'FIREBASE_WEB_PROJECT_ID',
  );
  static const _firebaseWebAuthDomain = String.fromEnvironment(
    'FIREBASE_WEB_AUTH_DOMAIN',
  );
  static const _firebaseWebStorageBucket = String.fromEnvironment(
    'FIREBASE_WEB_STORAGE_BUCKET',
  );
  static const _firebaseWebMeasurementId = String.fromEnvironment(
    'FIREBASE_WEB_MEASUREMENT_ID',
  );

  static String _requiredConfig(String name, String value) {
    if (value.isEmpty) {
      throw StateError(
        'Missing required dart define $name. '
        'Run: flutter run -d chrome --dart-define-from-file=.env',
      );
    }
    return value;
  }
}
