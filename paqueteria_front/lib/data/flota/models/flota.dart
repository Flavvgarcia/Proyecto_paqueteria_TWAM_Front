class Flota {
  const Flota({
    required this.servicio,
    required this.resumen,
    this.capacidad = const {},
    required this.vehiculos,
  });

  final String servicio;
  final Map<String, ResumenTipoVehiculo> resumen;
  final Map<String, CapacidadTipoVehiculo> capacidad;
  final List<Vehiculo> vehiculos;

  factory Flota.fromJson(Map<String, dynamic> json) {
    final rawResumen = json['resumen'];
    if (rawResumen is! Map) {
      throw const FormatException('El resumen de flota no es valido.');
    }

    final resumen = <String, ResumenTipoVehiculo>{};
    for (final entry in rawResumen.entries) {
      if (entry.key is! String || entry.value is! Map) {
        throw const FormatException(
          'Un resumen de tipo de vehiculo no es valido.',
        );
      }
      resumen[entry.key as String] = ResumenTipoVehiculo.fromJson(
        Map<String, dynamic>.from(entry.value as Map),
      );
    }

    final capacidad = <String, CapacidadTipoVehiculo>{};
    final rawCapacidad = json['capacidad'];
    if (rawCapacidad is Map) {
      for (final entry in rawCapacidad.entries) {
        if (entry.key is String && entry.value is Map) {
          capacidad[entry.key as String] = CapacidadTipoVehiculo.fromJson(
            Map<String, dynamic>.from(entry.value as Map),
          );
        }
      }
    } else if (rawCapacidad != null) {
      throw const FormatException('La capacidad de flota no es valida.');
    }

    final rawVehiculos = json['vehiculos'];
    if (rawVehiculos is! List) {
      throw const FormatException('La lista de vehiculos no es valida.');
    }

    return Flota(
      servicio: _requiredString(json['servicio'], 'servicio'),
      resumen: resumen,
      capacidad: capacidad,
      vehiculos: rawVehiculos.map((item) {
        if (item is! Map) {
          throw const FormatException('Un vehiculo no es un objeto valido.');
        }
        return Vehiculo.fromJson(Map<String, dynamic>.from(item));
      }).toList(),
    );
  }
}

class ResumenTipoVehiculo {
  const ResumenTipoVehiculo({
    required this.apartado,
    required this.disponible,
    required this.enRuta,
    required this.mantenimiento,
    required this.total,
    this.pedidos = 0,
  });

  final int apartado;
  final int disponible;
  final int enRuta;
  final int mantenimiento;
  final int total;
  final int pedidos;

  factory ResumenTipoVehiculo.fromJson(Map<String, dynamic> json) {
    return ResumenTipoVehiculo(
      apartado: _requiredInt(json['apartado'], 'apartado'),
      disponible: _requiredInt(json['disponible'], 'disponible'),
      enRuta: _requiredInt(json['en_ruta'], 'en_ruta'),
      mantenimiento: _requiredInt(json['mantenimiento'], 'mantenimiento'),
      total: _requiredInt(json['total'], 'total'),
      pedidos: _optionalInt(json['pedidos']) ?? 0,
    );
  }
}

class CapacidadTipoVehiculo {
  const CapacidadTipoVehiculo({
    required this.kg,
    required this.litros,
    required this.pedidos,
  });

  final num kg;
  final num litros;
  final int pedidos;

  factory CapacidadTipoVehiculo.fromJson(Map<String, dynamic> json) =>
      CapacidadTipoVehiculo(
        kg: _requiredNum(json['kg'], 'kg'),
        litros: _requiredNum(json['litros'], 'litros'),
        pedidos: _requiredInt(json['pedidos'], 'pedidos'),
      );
}

class Vehiculo {
  const Vehiculo({
    required this.clave,
    required this.desde,
    required this.estado,
    required this.folio,
    required this.tipo,
    this.ocupacion,
    this.paradas = const [],
  });

  final String clave;
  final String desde;
  final String estado;
  final String? folio;
  final String tipo;
  final OcupacionVehiculo? ocupacion;
  final List<ParadaVehiculo> paradas;

  factory Vehiculo.fromJson(Map<String, dynamic> json) {
    final rawFolio = json['folio'];
    if (rawFolio != null && rawFolio is! String) {
      throw const FormatException('El folio del vehiculo no es valido.');
    }
    final rawOcupacion = json['ocupacion'];
    if (rawOcupacion != null && rawOcupacion is! Map) {
      throw const FormatException('La ocupacion del vehiculo no es valida.');
    }
    final rawParadas = json['paradas'];
    if (rawParadas != null && rawParadas is! List) {
      throw const FormatException('Las paradas del vehiculo no son validas.');
    }

    return Vehiculo(
      clave: _requiredString(json['clave'], 'clave'),
      desde: _requiredString(json['desde'], 'desde'),
      estado: _requiredString(json['estado'], 'estado'),
      folio: rawFolio as String?,
      tipo: _requiredString(json['tipo'], 'tipo'),
      ocupacion: rawOcupacion is Map
          ? OcupacionVehiculo.fromJson(Map<String, dynamic>.from(rawOcupacion))
          : null,
      paradas: (rawParadas as List? ?? const [])
          .map((item) => ParadaVehiculo.fromJson(_mapValue(item, 'parada')))
          .toList(),
    );
  }
}

class OcupacionVehiculo {
  const OcupacionVehiculo({
    required this.kg,
    required this.litros,
    required this.maxKg,
    required this.maxLitros,
    required this.maxPedidos,
    required this.pedidos,
  });

  final num kg;
  final num litros;
  final num maxKg;
  final num maxLitros;
  final int maxPedidos;
  final int pedidos;

  factory OcupacionVehiculo.fromJson(Map<String, dynamic> json) =>
      OcupacionVehiculo(
        kg: _optionalNum(json['kg']) ?? 0,
        litros: _optionalNum(json['litros']) ?? 0,
        maxKg: _optionalNum(json['max_kg']) ?? 0,
        maxLitros: _optionalNum(json['max_litros']) ?? 0,
        maxPedidos: _optionalInt(json['max_pedidos']) ?? 0,
        pedidos: _optionalInt(json['pedidos']) ?? 0,
      );
}

class ParadaVehiculo {
  const ParadaVehiculo({
    required this.folio,
    required this.kg,
    required this.litros,
    required this.minAcumulado,
    required this.orden,
    required this.solo,
  });

  final String folio;
  final num kg;
  final num litros;
  final num? minAcumulado;
  final int orden;
  final bool? solo;

  factory ParadaVehiculo.fromJson(Map<String, dynamic> json) => ParadaVehiculo(
    folio: _requiredString(json['folio'], 'folio'),
    kg: _optionalNum(json['kg']) ?? 0,
    litros: _optionalNum(json['litros']) ?? 0,
    minAcumulado: _optionalNum(json['min_acumulado']),
    orden: _optionalInt(json['orden']) ?? 0,
    solo: json['solo'] is bool ? json['solo'] as bool : null,
  );
}

String _requiredString(Object? value, String field) {
  if (value is! String) {
    throw FormatException('El campo "$field" debe ser texto.');
  }
  return value;
}

Map<String, dynamic> _mapValue(Object? value, String field) {
  if (value is! Map) {
    throw FormatException('El campo "$field" debe ser un objeto.');
  }
  return Map<String, dynamic>.from(value);
}

num _requiredNum(Object? value, String field) {
  if (value is num && value.isFinite) return value;
  throw FormatException('El campo "$field" debe ser numerico.');
}

num? _optionalNum(Object? value) =>
    value is num && value.isFinite ? value : null;

int? _optionalInt(Object? value) {
  if (value is int) return value;
  if (value is num && value == value.roundToDouble()) return value.toInt();
  return null;
}

int _requiredInt(Object? value, String field) {
  if (value is int) return value;
  if (value is num && value == value.roundToDouble()) return value.toInt();
  throw FormatException('El campo "$field" debe ser un numero entero.');
}
