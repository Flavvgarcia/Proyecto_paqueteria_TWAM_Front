import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paqueteria_front/data/auth/repository/auth_repository.dart';

Dio _dioQueResponde(
  Object? body, {
  int status = 200,
  void Function(RequestOptions)? alPedir,
}) {
  final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        alPedir?.call(options);
        handler.resolve(
          Response<Object?>(
            requestOptions: options,
            statusCode: status,
            data: body,
          ),
        );
      },
    ),
  );
  return dio;
}

void main() {
  test('login POSTs the credentials and parses token + user', () async {
    RequestOptions? pedido;
    final repo = AuthRepository(
      client: _dioQueResponde({
        'token': 't0k3n',
        'usuario': {'id': 1, 'nombre': 'Ana', 'rol': 'admin'},
      }, alPedir: (o) => pedido = o),
    );

    final sesion = await repo.login(email: 'ana@llevo.mx', password: 'secreta123');

    expect(pedido?.method, 'POST');
    expect(pedido?.path, '/auth/login');
    expect(pedido?.data, {'email': 'ana@llevo.mx', 'password': 'secreta123'});
    expect(sesion.token, 't0k3n');
    expect(sesion.usuario.esAdmin, isTrue);
  });

  test('registro omits an empty phone', () async {
    RequestOptions? pedido;
    final repo = AuthRepository(
      client: _dioQueResponde({
        'token': 't',
        'usuario': {'id': 5, 'nombre': 'Luis', 'rol': 'cliente'},
      }, status: 201, alPedir: (o) => pedido = o),
    );

    await repo.registro(
      nombre: 'Luis',
      email: 'luis@correo.mx',
      password: 'secreta123',
      telefono: '',
    );

    expect(pedido?.path, '/auth/registro');
    expect((pedido?.data as Map).containsKey('telefono'), isFalse);
  });

  test('yo reads the user out of the response', () async {
    final repo = AuthRepository(
      client: _dioQueResponde({
        'usuario': {
          'id': 2,
          'nombre': 'María',
          'rol': 'repartidor',
          'vehiculo': 'BICI-02',
        },
      }),
    );

    final usuario = await repo.yo();

    expect(usuario.esRepartidor, isTrue);
    expect(usuario.vehiculo, 'BICI-02');
  });
}
