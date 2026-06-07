import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monk_doc/shared/domain/document_access_policy.dart';

final documentAccessPolicyProvider = Provider<DocumentAccessPolicy>((ref) {
  return const DocumentAccessPolicy();
});
