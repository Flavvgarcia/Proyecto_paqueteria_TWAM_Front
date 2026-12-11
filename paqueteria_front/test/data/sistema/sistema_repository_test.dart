import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paqueteria_front/data/sistema/repository/sistema_repository.dart';

Dio _dio(Object? body, {void Function(RequestOptions)? alPedir}) {
  final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        alPedir?.call(options);
        handler.resolve(Response<Object?>(requestOptions: options, statusCode: 200, data: body));
      },
    ),
  );
  return dio;
}

void main() {
  test('reads the health of every service and counts the broken ones', () async {
    final repo = SistemaRepository(
      client: _dio({
        'hora': '2026-12-11 00:12:05',
        'servicios': [
          {'servicio': 'gateway', 'estado': 'ok', 'http': 200, 'ms': 0},
          {'servicio': 'rutas', 'estado': 'ok', 'http': 200, 'ms': 13},
          {
            'servicio': 'asistente',
            'estado': 'no responde',
            'http': null,
            'ms': 7,
            'detalle': {'error': 'ConnectionError'},
          },
        ],
      }),
    );

    final estado = await repo.estado();

    expect(estado.servicios, hasLength(3));
    expect(estado.caidos, 1);
    expect(estado.servicios.last.ok, isFalse);
    expect(estado.servicios.last.detalle['error'], 'ConnectionError');
  });

  test('compares both route engines, even when one fails', () async {
    RequestOptions? pedido;
    final repo = SistemaRepository(
      client: _dio({
        'medio': 'moto',
        'dijkstra': {'error': 'no hay grafo'},
        'ors': {'km': 3.1, 'minutos': 6.2, 'milisegundos': 7},
      }, alPedir: (o) => pedido = o),
    );

    final r = await repo.comparar(lat: 19.7024, lng: -101.1923, medio: 'moto');

    expect(pedido?.path, '/comparar');
    expect(pedido?.queryParameters['medio'], 'moto');
    expect(r.dijkstra.error, 'no hay grafo');
    expect(r.ors.km, 3.1);
    expect(r.ors.ms, 7);
    expect(r.diferenciaPorciento, isNull);
  });

  test('lists accounts with their active flag', () async {
    final repo = SistemaRepository(
      client: _dio({
        'usuarios': [
          {'id': 1, 'nombre': 'Ana', 'rol': 'admin', 'activo': true},
          {'id': 2, 'nombre': 'María', 'rol': 'repartidor', 'vehiculo': 'BICI-02', 'activo': false},
        ],
      }),
    );

    final usuarios = await repo.usuarios();

    expect(usuarios.last.activo, isFalse);
    expect(usuarios.last.vehiculo, 'BICI-02');
  });

  test('finds an order by its X-Request-ID', () async {
    RequestOptions? pedido;
    final repo = SistemaRepository(
      client: _dio({'folio': 'LL-1', 'estado': 'registrado', 'traza': []}, alPedir: (o) => pedido = o),
    );

    final p = await repo.buscarPeticion('7fa4b6815dd04f4b');

    expect(pedido?.path, '/peticiones/7fa4b6815dd04f4b');
    expect(p.folio, 'LL-1');
  });
}
