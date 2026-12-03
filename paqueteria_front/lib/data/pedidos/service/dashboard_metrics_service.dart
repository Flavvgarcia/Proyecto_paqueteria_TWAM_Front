import '../models/dashboard_metrics.dart';
import '../repository/dashboard_metrics_repository.dart';

class DashboardMetricsService {
  DashboardMetricsService({DashboardMetricsRepository? repository})
    : _repository = repository ?? DashboardMetricsRepository();

  final DashboardMetricsRepository _repository;

  Future<DashboardMetrics> obtener({required int dias}) =>
      _repository.get(dias: dias);
}
