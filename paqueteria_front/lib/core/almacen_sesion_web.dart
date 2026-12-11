import 'package:web/web.dart' as web;

const _clave = 'llevo_sesion';

/// En web la sesión se guarda en localStorage: recargar la página (F5) no saca al usuario.
/// Si el navegador bloquea el almacenamiento (modo privado), funciona igual, solo en memoria.
class AlmacenSesion {
  AlmacenSesion._();

  static String? _respaldo;

  static String? leer() {
    try {
      return web.window.localStorage.getItem(_clave) ?? _respaldo;
    } catch (_) {
      return _respaldo;
    }
  }

  static void guardar(String valor) {
    _respaldo = valor;
    try {
      web.window.localStorage.setItem(_clave, valor);
    } catch (_) {}
  }

  static void borrar() {
    _respaldo = null;
    try {
      web.window.localStorage.removeItem(_clave);
    } catch (_) {}
  }
}
