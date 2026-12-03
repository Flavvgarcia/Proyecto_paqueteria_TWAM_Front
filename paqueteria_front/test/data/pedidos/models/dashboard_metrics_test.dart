import 'package:flutter_test/flutter_test.dart';
import 'package:paqueteria_front/data/pedidos/models/dashboard_metrics.dart';

void main() {
  test('parses the metrics endpoint response, including fleet summaries', () {
    final metrics = DashboardMetrics.fromJson({
      'dias': 7,
      'desde': '2026-11-24',
      'resumen': {
        'total': 29,
        'entregados': 7,
        'plan_b': 2,
        'ingresos_mxn': 1250.5,
        'ticket_promedio_mxn': 43.12,
        'km_promedio': 6.4,
        'minutos_entrega_promedio': null,
      },
      'por_dia': [
        {'dia': '2026-11-24', 'pedidos': 4, 'entregados': 1},
      ],
      'estado': {'registrado': 13, 'en_camino': 9, 'entregado': 7},
      'medio': {'bicicleta': 5},
      'prioridad': {'normal': 29},
      'ruta': {'dijkstra': 4},
      'motor_elegido': {'ors': 3},
      'clima': {'despejado': 29},
      'clima_fuente': {'manual': 9, 'open-meteo': 20},
      'flota': {
        'pedidos_por_vehiculo': 1.21,
        'por_tipo': {
          'bicicleta': {
            'apartado': 3,
            'disponible': 2,
            'en_ruta': 0,
            'mantenimiento': 0,
            'pedidos': 5,
            'total': 5,
          },
        },
      },
    });

    expect(metrics.dias, 7);
    expect(metrics.resumen.total, 29);
    expect(metrics.resumen.ingresosMxn, 1250.5);
    expect(metrics.resumen.minutosEntregaPromedio, isNull);
    expect(metrics.porDia.single.entregados, 1);
    expect(metrics.estado['en_camino'], 9);
    expect(metrics.climaFuente['open-meteo'], 20);
    expect(metrics.flota?.porTipo['bicicleta']?.apartado, 3);
    expect(metrics.flota?.pedidosPorVehiculo, 1.21);
  });

  test('accepts a missing fleet summary and validates malformed fields', () {
    final metrics = DashboardMetrics.fromJson({
      'dias': 1,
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
    });

    expect(metrics.flota, isNull);
    expect(
      () => DashboardMetrics.fromJson({'dias': 'siete'}),
      throwsFormatException,
    );
  });
}
