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

  test('reads the backend trace, model decision and request ids', () {
    final pedido = PedidoDetalle.fromJson({
      'folio': 'LL-9',
      'estado': 'registrado',
      'medio': 'moto',
      'distancia_km': 3.1,
      'distancia_fuente': 'dijkstra',
      'traza': [
        {'texto': 'gateway recibió la petición', 'servicio': 'gateway', 'ms': 0, 'hora': '14:52:03'},
        {'texto': 'rutas calculó el plan: 13 min (dijkstra)', 'servicio': 'rutas', 'ms': 115},
        'basura que se ignora',
      ],
      'decision': {
        'modelo': 'arbol',
        'ranking': [
          {'medio': 'dron', 'confianza': 0.7},
          {'medio': 'moto', 'confianza': 0.2},
          {'medio': 'camioneta', 'confianza': 0.1},
        ],
        'preferido_por_modelo': 'dron',
        'corregido_por_reglas': true,
        'alternativas': ['moto', 'camioneta'],
      },
      'peticion': {'id': '7fa4b6815dd04f4b', 'idempotency_key': null},
      'parada': {'orden': 2, 'total': 3, 'km_acumulado': 5.2, 'min_acumulado': 21},
      'plan': {'fuente': 'dijkstra', 'aviso': 'ORS no respondió', 'km': 3.1, 'minutos': 13},
      'clima_info': {
        'fuente': 'open-meteo',
        'hora': '2026-12-11T14:00',
        'detalle': {'lluvia_mm': 0.4},
      },
    });

    expect(pedido.traza, hasLength(2));
    expect(pedido.traza.last.servicio, 'rutas');
    expect(pedido.traza.last.ms, 115);
    expect(pedido.decision?.descartados, ['dron']);
    expect(pedido.decision?.corregidoPorReglas, isTrue);
    expect(pedido.peticion?.id, '7fa4b6815dd04f4b');
    expect(pedido.peticion?.idempotencyKey, isNull);
    expect(pedido.parada?.orden, 2);
    expect(pedido.parada?.minAcumulado, 21);
    expect(pedido.plan?.fuente, 'dijkstra');
    expect(pedido.plan?.aviso, 'ORS no respondió');
    expect(pedido.climaInfo?.hora, '2026-12-11T14:00');
    expect(pedido.climaInfo?.lluviaMm, 0.4);
    expect(pedido.distanciaFuente, 'dijkstra');
  });

  test('reads the package data (weight, size, care flags)', () {
    final pedido = PedidoDetalle.fromJson({
      'folio': 'LL-10',
      'estado': 'registrado',
      'paquete': {
        'peso_kg': 0.31,
        'largo_cm': 11.7,
        'ancho_cm': 7.6,
        'alto_cm': 10.6,
        'volumen_l': 0.94,
        'fragil': 1,
        'refrigerado': 0,
        'valor_declarado_mxn': 4603.0,
        'prioridad': 'mismo_dia',
        'zona_destino': 'periferia',
        'trafico': 'medio',
        'hora_salida': 3,
      },
    });

    final p = pedido.paquete!;
    expect(p.pesoKg, 0.31);
    expect(p.tieneMedidas, isTrue);
    expect(p.fragil, isTrue);
    expect(p.refrigerado, isFalse);
    expect(p.horaSalida, 3);
    expect(p.zonaDestino, 'periferia');
  });

  test('an order without a vehicle reads its place in the waiting queue', () {
    final pedido = PedidoDetalle.fromJson({
      'folio': 'LL-11',
      'estado': 'registrado',
      'medio': 'camioneta',
      'vehiculo': null,
      'en_espera': {'posicion': 2, 'de': 5, 'medio': 'camioneta'},
    });

    expect(pedido.esperaVehiculo, isTrue);
    expect(pedido.enEspera?.posicion, 2);
    expect(pedido.enEspera?.de, 5);
    expect(
      PedidoDetalle.fromJson({'folio': 'X', 'estado': 'registrado', 'vehiculo': 'CAM-01'}).esperaVehiculo,
      isFalse,
    );
  });

  test('older orders without trace or decision still parse', () {
    final pedido = PedidoDetalle.fromJson({'folio': 'VIEJO', 'estado': 'entregado'});
    expect(pedido.traza, isEmpty);
    expect(pedido.decision, isNull);
    expect(pedido.peticion, isNull);
    expect(pedido.parada, isNull);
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
