import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paqueteria_front/data/asistente/repository/assistant_repository.dart';

void main() {
  test(
    'POSTs the message and current folio to the assistant endpoint',
    () async {
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
      RequestOptions? capturedRequest;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            capturedRequest = options;
            handler.resolve(
              Response<Map<String, dynamic>>(
                requestOptions: options,
                data: {
                  'respuesta': 'Tu pedido llegará en unos 10 min.',
                  'folio': 'F56EEFBA',
                  'datos': {'estado': 'registrado'},
                },
              ),
            );
          },
        ),
      );

      final response = await AssistantRepository(client: dio)
          .sendMessage('¿Cuándo llega?', folio: 'F56EEFBA');

      expect(capturedRequest?.method, 'POST');
      expect(capturedRequest?.path, '/asistente');
      expect(capturedRequest?.data, {
        'mensaje': '¿Cuándo llega?',
        'folio': 'F56EEFBA',
      });
      expect(response['respuesta'], 'Tu pedido llegará en unos 10 min.');
    },
  );

  test('omits folio when no order is in context', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
    RequestOptions? capturedRequest;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          capturedRequest = options;
          handler.resolve(
            Response<Map<String, dynamic>>(
              requestOptions: options,
              data: {'respuesta': 'Hola', 'datos': null},
            ),
          );
        },
      ),
    );

    await AssistantRepository(client: dio).sendMessage('Hola');

    expect(capturedRequest?.data, {'mensaje': 'Hola'});
  });
}
