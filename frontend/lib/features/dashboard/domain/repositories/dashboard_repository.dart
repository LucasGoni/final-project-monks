import 'package:monk_doc/shared/models/dashboard_item.dart';
import 'package:monk_doc/shared/models/document_node.dart';

/// Define el contrato del dashboard principal.
abstract class DashboardRepository {
  Future<List<DashboardItem>> getQuickActions();

  Future<List<DocumentNode>> getRecentDocuments();
}
