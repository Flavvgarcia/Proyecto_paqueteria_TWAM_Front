import 'dart:convert';

class Pedido {
  final int? id;
  final String folio;
  final String medio;
  final String motivo;
  final String modelo;
  final bool planB;
  final String estado;
  final Map<String, dynamic> paquete;
  final DateTime? creadoEn;
  final String? vehiculo;

  /// A qué estados se puede pasar desde el actual (viene en GET /mis-pedidos).
  final List<String> siguientes;

  const Pedido({
    this.id,
    required this.folio,
    required this.medio,
    required this.motivo,
    required this.modelo,
    this.planB = false,
    required this.estado,
    required this.paquete,
    this.creadoEn,
    this.vehiculo,
    this.siguientes = const [],
  });

  factory Pedido.fromJson(Map<String, dynamic> json) {
    final rawPaquete = json['paquete'];
    Map<String, dynamic> paquete;
    if (rawPaquete is Map) {
      paquete = Map<String, dynamic>.from(rawPaquete);
    } else if (rawPaquete is String && rawPaquete.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawPaquete);
        paquete = decoded is Map
            ? Map<String, dynamic>.from(decoded)
            : <String, dynamic>{'value': decoded};
      } catch (_) {
        paquete = <String, dynamic>{'value': rawPaquete};
      }
    } else {
      paquete = <String, dynamic>{};
    }

    for (final key in [
      'plan',
      'tarifa',
      'historial',
      'distancia_km',
      'distancia_fuente',
      'motor',
      'clima',
    ]) {
      if (json.containsKey(key)) paquete.putIfAbsent(key, () => json[key]);
    }

    return Pedido(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? ''),
      folio: json['folio'] as String? ?? '',
      medio: json['medio'] as String? ?? '',
      motivo: json['motivo'] as String? ?? '',
      modelo: json['modelo'] as String? ?? '',
      planB: json['plan_b'] == true,
      estado: json['estado'] as String? ?? 'registrado',
      paquete: paquete,
      creadoEn: DateTime.tryParse(json['creado_en']?.toString() ?? ''),
      vehiculo: json['vehiculo'] is String ? json['vehiculo'] as String : null,
      siguientes: (json['siguientes'] is List ? json['siguientes'] as List : const [])
          .whereType<String>()
          .toList(),
    );
  }

  /// Con qué se calculó la ruta de verdad: "openrouteservice", "dijkstra", "estimado"...
  String? get fuenteRuta {
    final plan = paquete['plan'];
    final fuente = plan is Map ? plan['fuente'] : null;
    return fuente is String ? fuente : null;
  }

  num? get total {
    final tarifa = paquete['tarifa'];
    final valor = tarifa is Map ? tarifa['total'] : null;
    return valor is num ? valor : null;
  }

  String? get prioridad {
    final tarifa = paquete['tarifa'];
    final value = tarifa is Map ? tarifa['prioridad'] : paquete['prioridad'];
    return value is String ? value.trim().toLowerCase() : null;
  }

  /// Peso y cuidados del paquete (vienen en `paquete` desde que el backend lo regresa).
  num? get pesoKg {
    final v = paquete['peso_kg'];
    return v is num ? v : null;
  }

  bool get fragil => paquete['fragil'] == true || paquete['fragil'] == 1;
  bool get refrigerado =>
      paquete['refrigerado'] == true || paquete['refrigerado'] == 1;

  double? get distanciaKm {
    final value = paquete['distancia_km'];
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '');
  }

  Map<String, dynamic> toJson() {
    return {
      'folio': folio,
      'medio': medio,
      'motivo': motivo,
      'modelo': modelo,
      'plan_b': planB,
      'estado': estado,
      'paquete': paquete,
    };
  }
}
