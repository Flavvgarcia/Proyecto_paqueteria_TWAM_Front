import 'package:flutter_test/flutter_test.dart';
import 'package:paqueteria_front/data/repartidor/models/repartidor_ruta.dart';

void main() {
  test('parses a waiting route and selects stop one as the current order', () {
    final route = RepartidorRuta.fromJson({
      'servicio': 'pedidos',
      'motor': 'dijkstra',
      'nota': null,
      'almacen': {'lat': 19.72, 'lng': -101.18},
      'posicion': {
        'en_almacen': true,
        'lat': 19.72,
        'lng': -101.18,
      },
      'ocupacion': {
        'kg': 2.5,
        'litros': 8,
        'max_kg': 25,
        'max_litros': 90,
        'max_pedidos': 5,
        'pedidos': 2,
      },
      'paradas': [
        {
          'folio': 'ORD-002',
          'estado': 'registrado',
          'fragil': 0,
          'refrigerado': 1,
          'kg': 1.5,
          'litros': 4,
          'km_acumulado': 2.1,
          'min_acumulado': 8,
          'orden': 2,
          'prioridad': 'normal',
          'zona': 'centro',
          'destino': {'lat': 19.7, 'lng': -101.19},
        },
        {
          'folio': 'ORD-001',
          'estado': 'registrado',
          'fragil': 1,
          'refrigerado': 0,
          'kg': 1,
          'litros': 4,
          'km_acumulado': 1.2,
          'min_acumulado': 5,
          'orden': 1,
          'prioridad': 'urgente',
          'zona': 'sur',
          'destino': {'lat': 19.71, 'lng': -101.2},
        },
      ],
      'tramo': {
        'fuente': 'dijkstra',
        'hacia': 'ORD-001',
        'km': 1.2,
        'minutos': 5,
        'trazo': [
          [19.72, -101.18],
          [19.71, -101.2],
        ],
      },
      'vehiculo': {
        'clave': 'MOTO-01',
        'desde': '2026-12-01 10:14:21',
        'estado': 'apartado',
        'tipo': 'moto',
      },
    });

    expect(route.motor, 'dijkstra');
    expect(route.posicion?.enAlmacen, isTrue);
    expect(route.ocupacion.maxPedidos, 5);
    expect(route.paradas, hasLength(2));
    expect(route.pedidoActual?.folio, 'ORD-001');
    expect(route.pedidoActual?.fragil, isTrue);
    expect(route.pedidoActual?.refrigerado, isFalse);
    expect(route.pedidoActual?.coordenada?.latitude, 19.71);
    expect(route.tramo?.minutos, 5);
    expect(route.tramo?.trazo, hasLength(2));
  });

  test('parses an empty finished route with no current stop or leg', () {
    final route = RepartidorRuta.fromJson({
      'servicio': 'pedidos',
      'motor': 'ors',
      'nota': null,
      'almacen': {'lat': 19.72, 'lng': -101.18},
      'posicion': {
        'en_almacen': true,
        'lat': 19.72,
        'lng': -101.18,
      },
      'ocupacion': {
        'kg': 0,
        'litros': 0,
        'max_kg': 8,
        'max_litros': 40,
        'max_pedidos': 3,
        'pedidos': 0,
      },
      'paradas': [],
      'tramo': null,
      'vehiculo': {
        'clave': 'BICI-02',
        'desde': '2026-11-26 01:26:23',
        'estado': 'disponible',
        'tipo': 'bicicleta',
      },
    });

    expect(route.paradas, isEmpty);
    expect(route.pedidoActual, isNull);
    expect(route.tramo, isNull);
  });

  test('rejects invalid route response shapes', () {
    expect(
      () => RepartidorRuta.fromJson({'servicio': 'pedidos'}),
      throwsFormatException,
    );
  });
}
