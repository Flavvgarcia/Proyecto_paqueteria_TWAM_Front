import 'package:flutter_test/flutter_test.dart';
import 'package:paqueteria_front/data/auth/models/usuario.dart';

void main() {
  test('each role lands on its own home screen', () {
    expect(
      Usuario.fromJson({'id': 1, 'nombre': 'Ana', 'rol': 'admin'}).inicio,
      '/dashboard',
    );
    expect(
      Usuario.fromJson({
        'id': 2,
        'nombre': 'María',
        'rol': 'repartidor',
        'vehiculo': 'BICI-02',
      }).inicio,
      '/repartidor/ruta/BICI-02?motor=dijkstra',
    );
    expect(
      Usuario.fromJson({'id': 3, 'nombre': 'Luis', 'rol': 'cliente'}).inicio,
      '/mis-pedidos',
    );
  });

  test('rejects an unknown role instead of guessing permissions', () {
    expect(
      () => Usuario.fromJson({'nombre': 'X', 'rol': 'superusuario'}),
      throwsFormatException,
    );
  });

  test('round-trips through JSON (used to keep the session on reload)', () {
    final usuario = Usuario.fromJson({
      'id': 2,
      'nombre': 'maría',
      'rol': 'repartidor',
      'email': 'maria@llevo.mx',
      'vehiculo': 'BICI-02',
    });
    final copia = Usuario.fromJson(usuario.toJson());

    expect(copia.email, 'maria@llevo.mx');
    expect(copia.vehiculo, 'BICI-02');
    expect(copia.inicial, 'M');
    expect(copia.rolLegible, 'Repartidor · BICI-02');
  });

  test('a login response needs both token and user', () {
    final sesion = SesionIniciada.fromJson({
      'token': 'abc',
      'usuario': {'id': 1, 'nombre': 'Ana', 'rol': 'admin'},
    });
    expect(sesion.token, 'abc');
    expect(sesion.usuario.esAdmin, isTrue);
    expect(
      () => SesionIniciada.fromJson({'usuario': {'nombre': 'Ana', 'rol': 'admin'}}),
      throwsFormatException,
    );
  });
}
