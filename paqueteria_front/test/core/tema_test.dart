import 'package:flutter_test/flutter_test.dart';
import 'package:paqueteria_front/core/tema.dart';

void main() {
  test('formats numbers without useless decimals', () {
    expect(formatoNumero(7.0), '7');
    expect(formatoNumero(7.25), '7.3');
    expect(formatoNumero(1.3, decimales: 2), '1.30');
  });

  test('takes the hour out of backend dates', () {
    expect(soloHora('2026-12-11T14:00'), '14:00');
    expect(soloHora('2026-12-11 09:05:46'), '09:05');
    expect(soloHora(null), '');
  });
}
