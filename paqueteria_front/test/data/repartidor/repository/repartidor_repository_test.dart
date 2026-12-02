import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paqueteria_front/data/repartidor/repository/repartidor_repository.dart';

void main() {
  test(
    'requests the selected vehicle route with motor and operator auth',
    () async {
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
      dio.options.headers['Authorization'] = 'Bearer operator-key';
      RequestOptions? capturedRequest;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            capturedRequest = options;
            handler.resolve(
              Response<Map<String, dynamic>>(
                requestOptions: options,
                data: {
                  'servicio': 'pedidos',
                  'motor': 'dijkstra',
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
                    'clave': 'BICI-01',
                    'estado': 'disponible',
                    'tipo': 'bicicleta',
                  },
                },
              ),
            );
          },
        ),
      );

      final route = await RepartidorRepository(client: dio)
          .obtenerRuta('BICI-01', motor: 'dijkstra');

      expect(capturedRequest?.method, 'GET');
      expect(capturedRequest?.path, '/repartidor/BICI-01');
      expect(capturedRequest?.queryParameters['motor'], 'dijkstra');
      expect(capturedRequest?.headers['Authorization'], 'Bearer operator-key');
      expect(route.vehiculo.clave, 'BICI-01');
      expect(route.paradas, isEmpty);
    },
  );
}
