class Flota {
  const Flota({
    required this.servicio,
    required this.resumen,
    required this.vehiculos,
  });

  final String servicio;
  final Map<String, ResumenTipoVehiculo> resumen;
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

    final rawVehiculos = json['vehiculos'];
    if (rawVehiculos is! List) {
      throw const FormatException('La lista de vehiculos no es valida.');
    }

    return Flota(
      servicio: _requiredString(json['servicio'], 'servicio'),
      resumen: resumen,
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
  });

  final int apartado;
  final int disponible;
  final int enRuta;
  final int mantenimiento;
  final int total;

  factory ResumenTipoVehiculo.fromJson(Map<String, dynamic> json) {
    return ResumenTipoVehiculo(
      apartado: _requiredInt(json['apartado'], 'apartado'),
      disponible: _requiredInt(json['disponible'], 'disponible'),
      enRuta: _requiredInt(json['en_ruta'], 'en_ruta'),
      mantenimiento: _requiredInt(json['mantenimiento'], 'mantenimiento'),
      total: _requiredInt(json['total'], 'total'),
    );
  }
}

class Vehiculo {
  const Vehiculo({
    required this.clave,
    required this.desde,
    required this.estado,
    required this.folio,
    required this.tipo,
  });

  final String clave;
  final String desde;
  final String estado;
  final String? folio;
  final String tipo;

  factory Vehiculo.fromJson(Map<String, dynamic> json) {
    final rawFolio = json['folio'];
    if (rawFolio != null && rawFolio is! String) {
      throw const FormatException('El folio del vehiculo no es valido.');
    }

    return Vehiculo(
      clave: _requiredString(json['clave'], 'clave'),
      desde: _requiredString(json['desde'], 'desde'),
      estado: _requiredString(json['estado'], 'estado'),
      folio: rawFolio as String?,
      tipo: _requiredString(json['tipo'], 'tipo'),
    );
  }
}

String _requiredString(Object? value, String field) {
  if (value is! String) {
    throw FormatException('El campo "$field" debe ser texto.');
  }
  return value;
}

int _requiredInt(Object? value, String field) {
  if (value is int) return value;
  if (value is num && value == value.roundToDouble()) return value.toInt();
  throw FormatException('El campo "$field" debe ser un numero entero.');
}
