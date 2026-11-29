import 'package:flutter_test/flutter_test.dart';
import 'package:paqueteria_front/data/pedidos/models/pedido.dart';

void main() {
  test('reads priority and distance from the GET /pedidos response', () {
    final pedido = Pedido.fromJson({
      'folio': 'AA70A236',
      'medio': 'moto',
      'motivo': 'prueba',
      'modelo': 'arbol',
      'estado': 'registrado',
      'tarifa': {'prioridad': 'mismo_dia'},
      'distancia_km': 6.43,
    });

    expect(pedido.prioridad, 'mismo_dia');
    expect(pedido.distanciaKm, 6.43);
  });

  test('keeps API priority and distance when package data is also present', () {
    final pedido = Pedido.fromJson({
      'folio': 'AA70A236',
      'medio': 'moto',
      'motivo': 'prueba',
      'modelo': 'arbol',
      'estado': 'registrado',
      'paquete': {'peso_kg': 2.5},
      'tarifa': {'prioridad': 'express'},
      'distancia_km': '3.94',
    });

    expect(pedido.prioridad, 'express');
    expect(pedido.distanciaKm, 3.94);
    expect(pedido.paquete['peso_kg'], 2.5);
  });
}
