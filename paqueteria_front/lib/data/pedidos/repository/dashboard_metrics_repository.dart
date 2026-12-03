import 'package:dio/dio.dart';

import '../../../core/api_client.dart';
import '../models/dashboard_metrics.dart';

class DashboardMetricsRepository {
  DashboardMetricsRepository({Dio? client}) : _client = client ?? ApiClient.dio;

  final Dio _client;
  static const String _path = '/metricas';

  Future<DashboardMetrics> get({required int dias}) async {
    final response = await _client.get(_path, queryParameters: {'dias': dias});
    final rawData = response.data;
    final data = rawData is Map && rawData['data'] is Map
        ? rawData['data'] as Map
        : rawData;
    if (data is! Map) {
      throw const FormatException(
        'El servidor no devolvió un resumen de métricas válido.',
      );
    }
    return DashboardMetrics.fromJson(Map<String, dynamic>.from(data));
  }
}
