/// Fuera del navegador la sesión vive solo en memoria: se pierde al cerrar la app.
class AlmacenSesion {
  AlmacenSesion._();

  static String? _valor;

  static String? leer() => _valor;

  static void guardar(String valor) => _valor = valor;

  static void borrar() => _valor = null;
}
