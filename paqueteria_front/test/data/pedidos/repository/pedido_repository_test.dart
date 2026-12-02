import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paqueteria_front/data/pedidos/models/pedido_create_request.dart';
import 'package:paqueteria_front/data/pedidos/repository/pedido_repository.dart';

void main() {
  test(
    'PATCHes the requested order state with operator authorization',
    () async {
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
      dio.options.headers['Authorization'] = 'Bearer operator-key';
      RequestOptions? capturedRequest;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            capturedRequest = options;
            handler.resolve(
              Response<void>(requestOptions: options, statusCode: 204),
            );
          },
        ),
      );

      await PedidoRepository(client: dio).updateEstado('LL-1039', 'en_camino');

      expect(capturedRequest?.method, 'PATCH');
      expect(capturedRequest?.path, '/pedidos/LL-1039');
      expect(capturedRequest?.headers['Authorization'], 'Bearer operator-key');
      expect(capturedRequest?.data, {'estado': 'en_camino'});
    },
  );

  test('POSTs the create payload with its idempotency key', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
    RequestOptions? capturedRequest;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          capturedRequest = options;
          handler.resolve(
            Response<void>(requestOptions: options, statusCode: 201),
          );
        },
      ),
    );
    final repository = PedidoRepository(client: dio);
    const request = PedidoCreateRequest(
      pesoKg: 2.5,
      largoCm: 30,
      anchoCm: 20,
      altoCm: 15,
      valorDeclaradoMxn: 1200,
      horaSalida: 14,
      fragil: false,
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

    await repository.create(request, idempotencyKey: 'request-key');

    expect(capturedRequest?.method, 'POST');
    expect(capturedRequest?.path, '/pedidos');
    expect(capturedRequest?.headers['Idempotency-Key'], 'request-key');
    expect(capturedRequest?.data, request.toJson());
  });
}
