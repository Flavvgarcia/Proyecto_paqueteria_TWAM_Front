import 'package:flutter_test/flutter_test.dart';
import 'package:paqueteria_front/data/pedidos/models/pedido_detalle.dart';

void main() {
  test('parses route coordinates, assigned vehicle and delivery history', () {
    final pedido = PedidoDetalle.fromJson({
      'folio': 'B147FBD2',
      'estado': 'entregado',
      'creado_en': '2026-11-26 13:29:13',
      'medio': 'moto',
      'motivo': 'árbol de decisión, confianza 96%',
      'clima': 'lluvia',
      'plan_b': true,
      'clima_info': {
        'detalle': {'lluvia_mm': 0.9, 'viento_kmh': 6.9, 'rafagas_kmh': 17.6},
        'fuente': 'open-meteo',
        'hora': '2026-11-27T03:00',
      },
      'vehiculo': 'MOTO-01',
      'historial': [
        {'estado': 'en_camino', 'fecha': '2026-11-26 15:22:39'},
        {'estado': 'entregado', 'fecha': '2026-11-26 21:44:05'},
      ],
      'plan': {
        'fuente': 'openrouteservice',
        'origen': {'lat': 19.7229386, 'lng': -101.1858201},
        'destino': {'lat': 19.702423, 'lng': -101.1923185},
        'trazo': [
          [19.72323, -101.18611],
          [19.70282, -101.19231],
        ],
      },
      'tarifa': {
        'conceptos': [
          {'concepto': 'Banderazo moto', 'monto': 45},
        ],
        'servicio': 106.52,
        'seguro': 23.02,
        'multiplicador': 1.6,
        'total': 193,
        'moneda': 'MXN',
        'prioridad': 'mismo_dia',
      },
    });

    expect(pedido.vehiculo, 'MOTO-01');
    expect(pedido.historial.last.estado, 'entregado');
    expect(pedido.plan?.tieneRuta, isTrue);
    expect(pedido.plan?.trazo, hasLength(2));
    expect(pedido.tarifa?.total, 193);
    expect(pedido.tarifa?.prioridad, 'mismo_dia');
    expect(pedido.clima, 'lluvia');
    expect(pedido.planB, isTrue);
    expect(pedido.motorRuta, 'openrouteservice');
    expect(pedido.climaInfo?.vientoKmh, 6.9);
    expect(pedido.climaInfo?.rafagasKmh, 17.6);
    expect(pedido.climaInfo?.fuente, 'open-meteo');
  });

  test('reads the allowed next states and who signed each event', () {
    final pedido = PedidoDetalle.fromJson({
      'folio': 'LL-1',
      'estado': 'en_camino',
      'siguientes': ['entregado', 'cancelado'],
      'historial': [
        {'estado': 'registrado', 'fecha': '2026-12-01 10:00:00'},
        {
          'estado': 'en_camino',
          'fecha': '2026-12-01 11:00:00',
          'por': 'María (repartidor)',
        },
      ],
    });

    expect(pedido.siguientes, ['entregado', 'cancelado']);
    expect(pedido.historial.first.por, isNull);
    expect(pedido.historial.last.por, 'María (repartidor)');
  });

  test('route is unavailable when either endpoint is missing', () {
    final plan = PlanPedido.fromJson({
      'origen': {'lat': 19.7, 'lng': -101.1},
      'trazo': <List<num>>[],
    });

    expect(plan.tieneRuta, isFalse);
    expect(plan.destino, isNull);
  });
}
