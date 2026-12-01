import 'package:flutter_test/flutter_test.dart';
import 'package:paqueteria_front/data/flota/models/flota.dart';

void main() {
  test('parses flota response with resumen and vehiculos', () {
    final flota = Flota.fromJson({
      'servicio': 'flota',
      'resumen': {
        'bicicleta': {
          'apartado': 0,
          'disponible': 5,
          'en_ruta': 0,
          'mantenimiento': 0,
          'total': 5,
        },
      },
      'vehiculos': [
        {
          'clave': 'BICI-01',
          'desde': '2026-11-26 01:26:23',
          'estado': 'disponible',
          'folio': null,
          'tipo': 'bicicleta',
        },
      ],
    });

    expect(flota.servicio, 'flota');
    expect(flota.resumen['bicicleta']?.disponible, 5);
    expect(flota.vehiculos, hasLength(1));
    expect(flota.vehiculos.single.folio, isNull);
    expect(flota.vehiculos.single.clave, 'BICI-01');
  });

  test('rejects a response without a vehiculos list', () {
    expect(
      () =>
          Flota.fromJson({'servicio': 'flota', 'resumen': <String, dynamic>{}}),
      throwsFormatException,
    );
  });

  test('parses vehicle capacities, occupancy and assigned order stops', () {
    final flota = Flota.fromJson({
      'servicio': 'flota',
      'capacidad': {
        'moto': {'kg': 25, 'litros': 90, 'pedidos': 5},
      },
      'resumen': {
        'moto': {
          'apartado': 0,
          'disponible': 0,
          'en_ruta': 1,
          'mantenimiento': 0,
          'pedidos': 1,
          'total': 1,
        },
      },
      'vehiculos': [
        {
          'clave': 'MOTO-01',
          'desde': '2026-12-01 10:14:21',
          'estado': 'en_ruta',
          'tipo': 'moto',
          'ocupacion': {
            'kg': 2.5,
            'litros': 10,
            'max_kg': 25,
            'max_litros': 90,
            'max_pedidos': 5,
            'pedidos': 1,
          },
          'paradas': [
            {
              'folio': 'C074A6DE',
              'kg': 2.5,
              'litros': 10,
              'min_acumulado': 18,
              'orden': 1,
              'solo': true,
            },
          ],
        },
      ],
    });

    final vehicle = flota.vehiculos.single;
    expect(flota.capacidad['moto']?.litros, 90);
    expect(flota.resumen['moto']?.pedidos, 1);
    expect(vehicle.ocupacion?.kg, 2.5);
    expect(vehicle.paradas.single.folio, 'C074A6DE');
    expect(vehicle.paradas.single.minAcumulado, 18);
    expect(vehicle.paradas.single.orden, 1);
  });
}
