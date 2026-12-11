/// Lo que muestra la pestaña Sistema (solo admin): salud de los servicios, la comparación
/// de motores de ruta y las cuentas de usuario.
library;

class SaludServicio {
  const SaludServicio({
    required this.servicio,
    required this.estado,
    this.http,
    this.ms,
    this.detalle = const {},
  });

  final String servicio;

  /// ok, con problemas o no responde.
  final String estado;
  final int? http;
  final num? ms;
  final Map<String, dynamic> detalle;

  bool get ok => estado == 'ok';

  factory SaludServicio.fromJson(Map<String, dynamic> json) => SaludServicio(
    servicio: json['servicio'] is String ? json['servicio'] as String : '?',
    estado: json['estado'] is String ? json['estado'] as String : 'no responde',
    http: json['http'] is num ? (json['http'] as num).toInt() : null,
    ms: json['ms'] is num ? json['ms'] as num : null,
    detalle: json['detalle'] is Map
        ? Map<String, dynamic>.from(json['detalle'] as Map)
        : const {},
  );
}

class EstadoSistema {
  const EstadoSistema({required this.hora, required this.servicios});

  final String hora;
  final List<SaludServicio> servicios;

  int get caidos => servicios.where((s) => !s.ok).length;

  factory EstadoSistema.fromJson(Map<String, dynamic> json) => EstadoSistema(
    hora: json['hora'] is String ? json['hora'] as String : '',
    servicios: (json['servicios'] is List ? json['servicios'] as List : const [])
        .whereType<Map>()
        .map((s) => SaludServicio.fromJson(Map<String, dynamic>.from(s)))
        .toList(),
  );
}

/// El resultado de un motor en GET /comparar: km, minutos y cuánto tardó (o su error).
class ResultadoMotor {
  const ResultadoMotor({this.km, this.minutos, this.ms, this.nodos, this.error});

  final num? km;
  final num? minutos;
  final num? ms;

  /// Solo Dijkstra: cuántos nodos del grafo revisó antes de encontrar el camino.
  final int? nodos;
  final String? error;

  factory ResultadoMotor.fromJson(Object? raw) {
    if (raw is! Map) return const ResultadoMotor(error: 'sin respuesta');
    return ResultadoMotor(
      km: raw['km'] is num ? raw['km'] as num : null,
      minutos: raw['minutos'] is num ? raw['minutos'] as num : null,
      ms: raw['milisegundos'] is num ? raw['milisegundos'] as num : null,
      nodos: raw['nodos_explorados'] is num ? (raw['nodos_explorados'] as num).toInt() : null,
      error: raw['error'] is String ? raw['error'] as String : null,
    );
  }
}

class ComparacionMotores {
  const ComparacionMotores({
    required this.medio,
    required this.dijkstra,
    required this.ors,
    this.diferenciaPorciento,
  });

  final String medio;
  final ResultadoMotor dijkstra;
  final ResultadoMotor ors;

  /// Cuánto más largo (+) o corto (−) salió Dijkstra que ORS, en %.
  final num? diferenciaPorciento;

  factory ComparacionMotores.fromJson(Map<String, dynamic> json) => ComparacionMotores(
    medio: json['medio'] is String ? json['medio'] as String : '',
    dijkstra: ResultadoMotor.fromJson(json['dijkstra']),
    ors: ResultadoMotor.fromJson(json['ors']),
    diferenciaPorciento: json['diferencia_km_%'] is num ? json['diferencia_km_%'] as num : null,
  );
}

/// Una cuenta tal como la ve el admin (con si está activa).
class CuentaUsuario {
  const CuentaUsuario({
    required this.id,
    required this.nombre,
    required this.rol,
    required this.activo,
    this.email,
    this.telefono,
    this.vehiculo,
    this.creadoEn,
  });

  final int id;
  final String nombre;
  final String rol;
  final bool activo;
  final String? email;
  final String? telefono;
  final String? vehiculo;
  final String? creadoEn;

  factory CuentaUsuario.fromJson(Map<String, dynamic> json) {
    String? texto(Object? v) => v is String && v.isNotEmpty ? v : null;
    return CuentaUsuario(
      id: json['id'] is num ? (json['id'] as num).toInt() : 0,
      nombre: texto(json['nombre']) ?? '',
      rol: texto(json['rol']) ?? 'cliente',
      activo: json['activo'] != false,
      email: texto(json['email']),
      telefono: texto(json['telefono']),
      vehiculo: texto(json['vehiculo']),
      creadoEn: texto(json['creado_en']),
    );
  }
}
