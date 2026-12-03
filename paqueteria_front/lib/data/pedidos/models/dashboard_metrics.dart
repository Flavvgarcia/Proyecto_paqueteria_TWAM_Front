class DashboardMetrics {
  const DashboardMetrics({
    required this.dias,
    required this.desde,
    required this.resumen,
    required this.porDia,
    required this.estado,
    required this.medio,
    required this.prioridad,
    required this.ruta,
    required this.motorElegido,
    required this.clima,
    required this.climaFuente,
    required this.flota,
  });

  final int dias;
  final String? desde;
  final DashboardSummary resumen;
  final List<DailyOrders> porDia;
  final Map<String, int> estado;
  final Map<String, int> medio;
  final Map<String, int> prioridad;
  final Map<String, int> ruta;
  final Map<String, int> motorElegido;
  final Map<String, int> clima;
  final Map<String, int> climaFuente;
  final DashboardFleet? flota;

  factory DashboardMetrics.fromJson(Map<String, dynamic> json) {
    final rawDays = json['por_dia'];
    if (rawDays is! List) {
      throw const FormatException('La serie diaria de métricas no es válida.');
    }

    final rawFleet = json['flota'];
    if (rawFleet != null && rawFleet is! Map) {
      throw const FormatException('El resumen de flota no es válido.');
    }

    return DashboardMetrics(
      dias: _requiredInt(json['dias'], 'dias'),
      desde: _optionalString(json['desde'], 'desde'),
      resumen: DashboardSummary.fromJson(
        _requiredMap(json['resumen'], 'resumen'),
      ),
      porDia: rawDays
          .map((item) => DailyOrders.fromJson(_requiredMap(item, 'por_dia')))
          .toList(),
      estado: _countMap(json['estado'], 'estado'),
      medio: _countMap(json['medio'], 'medio'),
      prioridad: _countMap(json['prioridad'], 'prioridad'),
      ruta: _countMap(json['ruta'], 'ruta'),
      motorElegido: _countMap(json['motor_elegido'], 'motor_elegido'),
      clima: _countMap(json['clima'], 'clima'),
      climaFuente: _countMap(json['clima_fuente'], 'clima_fuente'),
      flota: rawFleet is Map
          ? DashboardFleet.fromJson(Map<String, dynamic>.from(rawFleet))
          : null,
    );
  }
}

class DashboardSummary {
  const DashboardSummary({
    required this.total,
    required this.entregados,
    required this.planB,
    required this.ingresosMxn,
    required this.ticketPromedioMxn,
    required this.kmPromedio,
    required this.minutosEntregaPromedio,
  });

  final int total;
  final int entregados;
  final int planB;
  final num? ingresosMxn;
  final num? ticketPromedioMxn;
  final num? kmPromedio;
  final num? minutosEntregaPromedio;

  factory DashboardSummary.fromJson(Map<String, dynamic> json) =>
      DashboardSummary(
        total: _requiredInt(json['total'], 'resumen.total'),
        entregados: _requiredInt(json['entregados'], 'resumen.entregados'),
        planB: _requiredInt(json['plan_b'], 'resumen.plan_b'),
        ingresosMxn: _optionalNum(json['ingresos_mxn'], 'resumen.ingresos_mxn'),
        ticketPromedioMxn: _optionalNum(
          json['ticket_promedio_mxn'],
          'resumen.ticket_promedio_mxn',
        ),
        kmPromedio: _optionalNum(json['km_promedio'], 'resumen.km_promedio'),
        minutosEntregaPromedio: _optionalNum(
          json['minutos_entrega_promedio'],
          'resumen.minutos_entrega_promedio',
        ),
      );
}

class DailyOrders {
  const DailyOrders({
    required this.dia,
    required this.pedidos,
    required this.entregados,
  });

  final String dia;
  final int pedidos;
  final int entregados;

  factory DailyOrders.fromJson(Map<String, dynamic> json) => DailyOrders(
    dia: _requiredString(json['dia'], 'por_dia.dia'),
    pedidos: _requiredInt(json['pedidos'], 'por_dia.pedidos'),
    entregados: _requiredInt(json['entregados'], 'por_dia.entregados'),
  );
}

class DashboardFleet {
  const DashboardFleet({
    required this.porTipo,
    required this.pedidosPorVehiculo,
  });

  final Map<String, FleetTypeMetrics> porTipo;
  final num? pedidosPorVehiculo;

  factory DashboardFleet.fromJson(Map<String, dynamic> json) {
    final rawTypes = _requiredMap(json['por_tipo'], 'flota.por_tipo');
    final types = <String, FleetTypeMetrics>{};
    for (final entry in rawTypes.entries) {
      types[entry.key] = FleetTypeMetrics.fromJson(
        _requiredMap(entry.value, 'flota.por_tipo.${entry.key}'),
      );
    }

    return DashboardFleet(
      porTipo: types,
      pedidosPorVehiculo: _optionalNum(
        json['pedidos_por_vehiculo'],
        'flota.pedidos_por_vehiculo',
      ),
    );
  }
}

class FleetTypeMetrics {
  const FleetTypeMetrics({
    required this.apartado,
    required this.disponible,
    required this.enRuta,
    required this.mantenimiento,
    required this.pedidos,
    required this.total,
  });

  final int apartado;
  final int disponible;
  final int enRuta;
  final int mantenimiento;
  final int pedidos;
  final int total;

  factory FleetTypeMetrics.fromJson(Map<String, dynamic> json) =>
      FleetTypeMetrics(
        apartado: _requiredInt(json['apartado'], 'flota.apartado'),
        disponible: _requiredInt(json['disponible'], 'flota.disponible'),
        enRuta: _requiredInt(json['en_ruta'], 'flota.en_ruta'),
        mantenimiento: _requiredInt(
          json['mantenimiento'],
          'flota.mantenimiento',
        ),
        pedidos: _requiredInt(json['pedidos'], 'flota.pedidos'),
        total: _requiredInt(json['total'], 'flota.total'),
      );
}

Map<String, dynamic> _requiredMap(Object? value, String field) {
  if (value is Map) return Map<String, dynamic>.from(value);
  throw FormatException('El campo "$field" debe ser un objeto.');
}

Map<String, int> _countMap(Object? value, String field) {
  final raw = _requiredMap(value, field);
  return raw.map(
    (key, count) => MapEntry(key, _requiredInt(count, '$field.$key')),
  );
}

String _requiredString(Object? value, String field) {
  if (value is String) return value;
  throw FormatException('El campo "$field" debe ser texto.');
}

String? _optionalString(Object? value, String field) {
  if (value == null || value is String) return value as String?;
  throw FormatException('El campo "$field" debe ser texto.');
}

int _requiredInt(Object? value, String field) {
  if (value is int) return value;
  if (value is num && value.isFinite && value == value.roundToDouble()) {
    return value.toInt();
  }
  throw FormatException('El campo "$field" debe ser un número entero.');
}

num? _optionalNum(Object? value, String field) {
  if (value == null) return null;
  if (value is num && value.isFinite) return value;
  throw FormatException('El campo "$field" debe ser numérico.');
}
