import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paqueteria_front/data/operador/repository/operador_repository.dart';

void main() {
  test('validates the operator key with a Bearer GET request', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
    RequestOptions? capturedRequest;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          capturedRequest = options;
          handler.resolve(
            Response<Map<String, dynamic>>(
              requestOptions: options,
              data: {'operador': true, 'servicio': 'pedidos'},
            ),
          );
        },
      ),
    );

    final valid = await OperadorRepository(client: dio).validarClave('secret');

    expect(valid, isTrue);
    expect(capturedRequest?.method, 'GET');
    expect(capturedRequest?.path, '/operador');
    expect(capturedRequest?.headers['Authorization'], 'Bearer secret');
  });

  test('rejects an invalid operator response shape', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          handler.resolve(
            Response<Map<String, dynamic>>(
              requestOptions: options,
              data: {'servicio': 'pedidos'},
            ),
          );
        },
      ),
    );

    await expectLater(
      OperadorRepository(client: dio).validarClave('secret'),
      throwsA(isA<FormatException>()),
    );
  });
}
