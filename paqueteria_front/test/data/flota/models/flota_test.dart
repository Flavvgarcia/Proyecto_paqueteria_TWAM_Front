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
}
