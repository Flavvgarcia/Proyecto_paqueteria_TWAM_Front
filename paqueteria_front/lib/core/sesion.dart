import 'dart:convert';

import '../data/auth/models/usuario.dart';
import 'almacen_sesion.dart';
import 'api_client.dart';

/// La sesión de quien usa la app: su token y quién es (rol, vehículo...).
///
/// - El token viaja en cada petición como `Authorization: Bearer <token>`
///   (se pone en los encabezados de [ApiClient.dio]).
/// - Se guarda en el navegador, así recargar la página no obliga a iniciar sesión otra vez.
/// - El backend decide qué puede hacer cada rol; aquí solo se usa para mostrar u ocultar
///   pantallas y botones.
class Sesion {
  Sesion._();

  static Usuario? _usuario;

  static Usuario? get usuario => _usuario;

  static bool get iniciada => _usuario != null;

  static String? get token {
    final encabezado = ApiClient.dio.options.headers['Authorization'];
    return encabezado is String && encabezado.startsWith('Bearer ')
        ? encabezado.substring('Bearer '.length)
        : null;
  }

  static void iniciar(String token, Usuario usuario) {
    _usuario = usuario;
    ApiClient.dio.options.headers['Authorization'] = 'Bearer $token';
    AlmacenSesion.guardar(
      jsonEncode({'token': token, 'usuario': usuario.toJson()}),
    );
  }

  static void cerrar() {
    _usuario = null;
    ApiClient.dio.options.headers.remove('Authorization');
    AlmacenSesion.borrar();
  }

  /// Carga la sesión guardada (sin preguntar al servidor). Regresa true si había una.
  static bool cargarGuardada() {
    final guardado = AlmacenSesion.leer();
    if (guardado == null) return false;
    try {
      final datos = jsonDecode(guardado);
      final token = datos is Map ? datos['token'] : null;
      final usuario = datos is Map ? datos['usuario'] : null;
      if (token is String && token.isNotEmpty && usuario is Map) {
        _usuario = Usuario.fromJson(Map<String, dynamic>.from(usuario));
        ApiClient.dio.options.headers['Authorization'] = 'Bearer $token';
        return true;
      }
    } catch (_) {
      // Guardado corrupto o de otra versión: se descarta.
    }
    cerrar();
    return false;
  }
}
