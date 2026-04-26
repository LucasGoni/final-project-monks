import 'package:monk_doc/features/dashboard/data/datasources/dashboard_remote_data_source.dart';
import 'package:monk_doc/shared/mocks/mock_data.dart';
import 'package:monk_doc/shared/models/dashboard_item.dart';
import 'package:monk_doc/shared/models/document_node.dart';

/// Devuelve el contenido mock del dashboard.
class DashboardMockDataSource implements DashboardRemoteDataSource {
  @override
  Future<List<DashboardItem>> getQuickActions() async =>
      MockData.dashboardActions;

  @override
  Future<List<DocumentNode>> getRecentDocuments() async =>
      MockData.recentDocuments;
}
