import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paqueteria_front/data/pedidos/models/pedido_create_request.dart';
import 'package:paqueteria_front/data/pedidos/repository/pedido_repository.dart';

void main() {
  test(
    'PATCHes the requested order state with the session token',
    () async {
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
      dio.options.headers['Authorization'] = 'Bearer token-de-sesion';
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
      expect(capturedRequest?.headers['Authorization'], 'Bearer token-de-sesion');
      expect(capturedRequest?.data, {'estado': 'en_camino'});
    },
  );

  test('GETs only the signed-in account orders from /mis-pedidos', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
    RequestOptions? capturedRequest;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          capturedRequest = options;
          handler.resolve(
            Response<Object?>(
              requestOptions: options,
              statusCode: 200,
              data: [
                {
                  'folio': 'LL-7',
                  'medio': 'moto',
                  'estado': 'registrado',
                  'vehiculo': 'MOTO-01',
                  'siguientes': ['en_camino', 'cancelado'],
                  'plan': {'fuente': 'dijkstra'},
                  'tarifa': {'total': 120},
                },
              ],
            ),
          );
        },
      ),
    );

    final pedidos = await PedidoRepository(client: dio).getMine();

    expect(capturedRequest?.path, '/mis-pedidos');
    expect(pedidos.single.vehiculo, 'MOTO-01');
    expect(pedidos.single.siguientes, contains('cancelado'));
    expect(pedidos.single.fuenteRuta, 'dijkstra');
    expect(pedidos.single.total, 120);
  });

  test('a plan B (503 with folio) still counts as created and returns the folio', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          handler.resolve(
            Response<Object?>(
              requestOptions: options,
              statusCode: 503,
              data: {'folio': 'AB12CD34', 'plan_b': true},
            ),
          );
        },
      ),
    );
    const request = PedidoCreateRequest(
      pesoKg: 1,
      largoCm: 10,
      anchoCm: 10,
      altoCm: 10,
      valorDeclaradoMxn: 100,
      horaSalida: 10,
      fragil: false,
      refrigerado: false,
      prioridad: 'normal',
      zonaDestino: 'centro',
      trafico: 'bajo',
      destinoLat: 19.7024,
      destinoLng: -101.1923,
      clima: 'auto',
      motor: 'ors',
      modelo: 'arbol',
    );

    final folio = await PedidoRepository(client: dio).create(
      request,
      idempotencyKey: 'clave-de-prueba-1',
    );

    expect(folio, 'AB12CD34');
  });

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
