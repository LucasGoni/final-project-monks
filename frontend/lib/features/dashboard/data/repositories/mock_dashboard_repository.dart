import 'package:monk_doc/features/dashboard/data/datasources/dashboard_remote_data_source.dart';
import 'package:monk_doc/features/dashboard/domain/repositories/dashboard_repository.dart';
import 'package:monk_doc/shared/models/dashboard_item.dart';
import 'package:monk_doc/shared/models/document_node.dart';

/// Implementa el repositorio del dashboard contra un datasource abstracto.
class MockDashboardRepository implements DashboardRepository {
  const MockDashboardRepository(this._dataSource);

  final DashboardRemoteDataSource _dataSource;

  @override
  Future<List<DashboardItem>> getQuickActions() =>
      _dataSource.getQuickActions();

  @override
  Future<List<DocumentNode>> getRecentDocuments() =>
      _dataSource.getRecentDocuments();
}
