import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paqueteria_front/widgets/comunes/chip_fuente.dart';

void main() {
  test('backups are marked so they look different', () {
    expect(Fuente.de('dijkstra').esRespaldo, isFalse);
    expect(Fuente.de('openrouteservice').etiqueta, 'ORS');
    expect(Fuente.de('estimado').esRespaldo, isTrue);
    expect(Fuente.de('supuesto').esRespaldo, isTrue);
    expect(Fuente.de(null).esRespaldo, isTrue);
    expect(Fuente.de('algo-nuevo').etiqueta, 'algo-nuevo');
  });

  testWidgets('shows the source with its prefix', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: ChipFuente('dijkstra', prefijo: 'con'))),
    );
    expect(find.text('con Dijkstra'), findsOneWidget);
  });
}
