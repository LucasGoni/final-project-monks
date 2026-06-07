import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:monk_doc/shared/errors/review_already_pending_exception.dart';

String mapAppErrorTitle(Object error) {
  if (error is FirebaseAuthException) {
    return 'Error de autenticación';
  }

  return 'Error';
}

String mapAppErrorMessage(Object error) {
  if (error is FirebaseAuthException) {
    return _mapFirebaseAuthError(error);
  }

  if (error is FirebaseFunctionsException) {
    return _mapFirebaseFunctionsError(error);
  }

  if (error is ReviewAlreadyPendingException) {
    return 'El documento ya tiene una revisión pendiente.';
  }

  final message = error.toString();
  if (message.startsWith('Exception: ')) {
    return message.replaceFirst('Exception: ', '');
  }

  return 'No pudimos completar la acción.';
}

String _mapFirebaseAuthError(FirebaseAuthException error) {
  return switch (error.code) {
    'user-not-found' => 'No existe una cuenta con ese email.',
    'wrong-password' ||
    'invalid-credential' => 'Email o contraseña incorrectos.',
    'invalid-email' => 'El email ingresado no es válido.',
    'email-already-in-use' => 'Ya existe una cuenta con ese email.',
    'weak-password' => 'La contraseña es demasiado débil.',
    'network-request-failed' => 'No pudimos conectar con Firebase.',
    _ => 'No pudimos completar la autenticación. Intentá de nuevo.',
  };
}

String _mapFirebaseFunctionsError(FirebaseFunctionsException error) {
  return switch (error.code) {
    'unauthenticated' => 'Tu sesión expiró. Volvé a iniciar sesión.',
    'permission-denied' =>
      error.message ?? 'No tenés permisos para esta acción.',
    'not-found' => error.message ?? 'El recurso ya no existe.',
    'failed-precondition' => error.message ?? 'La acción no está disponible.',
    'already-exists' => error.message ?? 'El recurso ya existe.',
    'invalid-argument' => error.message ?? 'Los datos enviados no son válidos.',
    'internal' => 'Error del servidor. Intentá de nuevo.',
    _ => error.message ?? 'No pudimos completar la acción.',
  };
}
