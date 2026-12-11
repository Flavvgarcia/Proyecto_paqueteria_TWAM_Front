import 'package:flutter_test/flutter_test.dart';
import 'package:paqueteria_front/data/asistente/assistant_folio.dart';

void main() {
  test('extracts independent eight-character hexadecimal folios', () {
    expect(extractAssistantFolio('¿Qué pasa con el pedido f56eefba?'), 'F56EEFBA');
    expect(extractAssistantFolio('AB12CD34, por favor'), 'AB12CD34');
  });

  test('ignores tokens without a digit or embedded in longer hex strings', () {
    expect(extractAssistantFolio('ABCDEFAB'), isNull);
    expect(extractAssistantFolio('XAB12CD34'), isNull);
    expect(extractAssistantFolio('AB12CD34F'), isNull);
  });
}
