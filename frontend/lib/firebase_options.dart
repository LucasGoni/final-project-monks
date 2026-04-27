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

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyANhoqLs5yzj1Z9rpY7MFctyzxXl3bImXI',
    appId: '1:775473671372:web:2ec43b91412d1bbd282669',
    messagingSenderId: '775473671372',
    projectId: 'monkdoc-17a9f',
    authDomain: 'monkdoc-17a9f.firebaseapp.com',
    storageBucket: 'monkdoc-17a9f.firebasestorage.app',
    measurementId: 'G-KH064RSBF9',
  );
}
