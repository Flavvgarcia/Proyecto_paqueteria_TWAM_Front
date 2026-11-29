class PedidoDetalle {
  const PedidoDetalle({
    required this.folio,
    required this.estado,
    required this.creadoEn,
    required this.medio,
    required this.motivo,
    required this.vehiculo,
    required this.historial,
    required this.plan,
    required this.tarifa,
    this.clima = '',
  });

  final String folio;
  final String estado;
  final String creadoEn;
  final String medio;
  final String motivo;
  final String? vehiculo;
  final List<PedidoEvento> historial;
  final PlanPedido? plan;
  final TarifaPedido? tarifa;
  final String clima;

  factory PedidoDetalle.fromJson(Map<String, dynamic> json) {
    final rawHistorial = json['historial'];
    if (rawHistorial != null && rawHistorial is! List) {
      throw const FormatException('El historial del pedido no es valido.');
    }

    final rawPlan = json['plan'];
    final rawTarifa = json['tarifa'];
    final rawVehiculo = json['vehiculo'];
    if (rawVehiculo != null && rawVehiculo is! String) {
      throw const FormatException('El vehiculo asignado no es valido.');
    }

    return PedidoDetalle(
      folio: _stringValue(json['folio']),
      estado: _stringValue(json['estado']),
      creadoEn: _stringValue(json['creado_en']),
      medio: _stringValue(json['medio']),
      motivo: _stringValue(json['motivo']),
      vehiculo: rawVehiculo as String?,
      historial: (rawHistorial as List? ?? const [])
          .map((item) => PedidoEvento.fromJson(_mapValue(item, 'evento')))
          .toList(),
      plan: rawPlan is Map
          ? PlanPedido.fromJson(Map<String, dynamic>.from(rawPlan))
          : null,
      tarifa: rawTarifa is Map
          ? TarifaPedido.fromJson(Map<String, dynamic>.from(rawTarifa))
          : null,
      clima: _stringValue(json['clima']),
    );
  }
}

class PedidoEvento {
  const PedidoEvento({required this.estado, required this.fecha});

  final String estado;
  final String fecha;

  factory PedidoEvento.fromJson(Map<String, dynamic> json) => PedidoEvento(
    estado: _stringValue(json['estado']),
    fecha: _stringValue(json['fecha']),
  );
}

class PlanPedido {
  const PlanPedido({
    required this.origen,
    required this.destino,
    required this.trazo,
    required this.indicacion,
    required this.kilometros,
    required this.minutos,
  });

  final CoordenadaPedido? origen;
  final CoordenadaPedido? destino;
  final List<CoordenadaPedido> trazo;
  final String? indicacion;
  final num? kilometros;
  final num? minutos;

  bool get tieneRuta => origen != null && destino != null;

  factory PlanPedido.fromJson(Map<String, dynamic> json) {
    final rawTrazo = json['trazo'];
    final trazo = <CoordenadaPedido>[];
    if (rawTrazo is List) {
      for (final item in rawTrazo) {
        if (item is List && item.length >= 2) {
          final latitude = _coordinateValue(item[0]);
          final longitude = _coordinateValue(item[1]);
          if (latitude != null && longitude != null) {
            trazo.add(
              CoordenadaPedido(latitude: latitude, longitude: longitude),
            );
          }
        }
      }
    }

    return PlanPedido(
      origen: CoordenadaPedido.tryParse(json['origen']),
      destino: CoordenadaPedido.tryParse(json['destino']),
      trazo: trazo,
      indicacion: json['indicacion'] is String
          ? json['indicacion'] as String
          : null,
      kilometros: _numericValue(json['km']),
      minutos: _numericValue(json['minutos']),
    );
  }
}

class CoordenadaPedido {
  const CoordenadaPedido({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;

  static CoordenadaPedido? tryParse(Object? json) {
    if (json is! Map) return null;
    final latitude = _coordinateValue(json['lat']);
    final longitude = _coordinateValue(json['lng']);
    if (latitude == null ||
        longitude == null ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      return null;
    }
    return CoordenadaPedido(latitude: latitude, longitude: longitude);
  }
}

class TarifaPedido {
  const TarifaPedido({
    required this.conceptos,
    required this.servicio,
    required this.seguro,
    required this.multiplicador,
    required this.total,
    required this.moneda,
    this.prioridad,
  });

  final List<ConceptoTarifa> conceptos;
  final num? servicio;
  final num? seguro;
  final num? multiplicador;
  final num? total;
  final String moneda;
  final String? prioridad;

  factory TarifaPedido.fromJson(Map<String, dynamic> json) {
    final rawConceptos = json['conceptos'];
    if (rawConceptos != null && rawConceptos is! List) {
      throw const FormatException('Los conceptos de tarifa no son validos.');
    }
    return TarifaPedido(
      conceptos: (rawConceptos as List? ?? const [])
          .map(
            (item) =>
                ConceptoTarifa.fromJson(_mapValue(item, 'concepto de tarifa')),
          )
          .toList(),
      servicio: _numericValue(json['servicio']),
      seguro: _numericValue(json['seguro']),
      multiplicador: _numericValue(json['multiplicador']),
      total: _numericValue(json['total']),
      moneda: _stringValue(json['moneda']),
      prioridad: json['prioridad'] is String
          ? (json['prioridad'] as String).trim().toLowerCase()
          : null,
    );
  }
}

class ConceptoTarifa {
  const ConceptoTarifa({required this.concepto, required this.monto});

  final String concepto;
  final num? monto;

  factory ConceptoTarifa.fromJson(Map<String, dynamic> json) => ConceptoTarifa(
    concepto: _stringValue(json['concepto']),
    monto: _numericValue(json['monto']),
  );
}

Map<String, dynamic> _mapValue(Object? value, String field) {
  if (value is! Map) {
    throw FormatException('El campo "$field" debe ser un objeto.');
  }
  return Map<String, dynamic>.from(value);
}

String _stringValue(Object? value) => value is String ? value : '';

double? _coordinateValue(Object? value) {
  if (value is! num || !value.toDouble().isFinite) return null;
  return value.toDouble();
}

num? _numericValue(Object? value) => value is num ? value : null;
