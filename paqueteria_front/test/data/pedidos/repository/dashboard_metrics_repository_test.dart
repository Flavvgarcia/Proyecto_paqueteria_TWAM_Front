import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paqueteria_front/data/pedidos/repository/dashboard_metrics_repository.dart';

void main() {
  test('requests the selected period from GET /metricas', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
    RequestOptions? capturedRequest;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          capturedRequest = options;
          handler.resolve(
            Response<Map<String, dynamic>>(
              requestOptions: options,
              data: {
                'dias': 7,
                'desde': null,
                'resumen': {
                  'total': 0,
                  'entregados': 0,
                  'plan_b': 0,
                  'ingresos_mxn': 0,
                  'ticket_promedio_mxn': null,
                  'km_promedio': null,
                  'minutos_entrega_promedio': null,
                },
                'por_dia': [],
                'estado': {},
                'medio': {},
                'prioridad': {},
                'ruta': {},
                'motor_elegido': {},
                'clima': {},
                'clima_fuente': {},
                'flota': null,
              },
            ),
          );
        },
      ),
    );

    final metrics = await DashboardMetricsRepository(client: dio).get(dias: 7);

    expect(capturedRequest?.method, 'GET');
    expect(capturedRequest?.path, '/metricas');
    expect(capturedRequest?.queryParameters['dias'], 7);
    expect(metrics.dias, 7);
  });
}
