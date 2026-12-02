import 'package:flutter_test/flutter_test.dart';
import 'package:paqueteria_front/data/pedidos/models/pedido_create_request.dart';

void main() {
  test(
    'serializes the POST contract including numeric flags and destination',
    () {
      const request = PedidoCreateRequest(
        pesoKg: 2.5,
        largoCm: 30,
        anchoCm: 20,
        altoCm: 15,
        valorDeclaradoMxn: 1200,
        horaSalida: 14,
        fragil: true,
        refrigerado: false,
        prioridad: 'normal',
        zonaDestino: 'centro',
        trafico: 'medio',
        destinoLat: 19.7024,
        destinoLng: -101.1923,
        clima: 'auto',
        motor: 'ors',
        modelo: 'arbol',
      );

      expect(request.toJson(), {
        'peso_kg': 2.5,
        'largo_cm': 30.0,
        'ancho_cm': 20.0,
        'alto_cm': 15.0,
        'valor_declarado_mxn': 1200.0,
        'hora_salida': 14,
        'fragil': 1,
        'refrigerado': 0,
        'prioridad': 'normal',
        'zona_destino': 'centro',
        'trafico': 'medio',
        'destino': {'lat': 19.7024, 'lng': -101.1923},
        'clima': 'auto',
        'motor': 'ors',
        'modelo': 'arbol',
      });
    },
  );
}
