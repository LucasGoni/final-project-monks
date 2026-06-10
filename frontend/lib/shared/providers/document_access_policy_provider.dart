import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monk_doc/shared/domain/document_access_policy.dart';

// proveedor de la política de acceso a documentos
final documentAccessPolicyProvider = Provider<DocumentAccessPolicy>((ref) {
  return const DocumentAccessPolicy();
});
