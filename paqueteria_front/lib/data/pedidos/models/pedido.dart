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
    );
  }

  String? get prioridad {
    final tarifa = paquete['tarifa'];
    final value = tarifa is Map ? tarifa['prioridad'] : paquete['prioridad'];
    return value is String ? value.trim().toLowerCase() : null;
  }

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
