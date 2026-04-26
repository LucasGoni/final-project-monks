import 'package:monk_doc/shared/models/dashboard_item.dart';
import 'package:monk_doc/shared/models/document_node.dart';

/// Define la interfaz futura para dashboard remoto.
abstract class DashboardRemoteDataSource {
  Future<List<DashboardItem>> getQuickActions();

  Future<List<DocumentNode>> getRecentDocuments();
}
