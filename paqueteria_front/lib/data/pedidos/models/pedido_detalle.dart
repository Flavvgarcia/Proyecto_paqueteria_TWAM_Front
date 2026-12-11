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
    this.planB = false,
    this.motorRuta,
    this.climaInfo,
    this.siguientes = const [],
    this.traza = const [],
    this.decision,
    this.peticion,
    this.parada,
    this.distanciaKm,
    this.distanciaFuente,
    this.paquete,
    this.enEspera,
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
  final bool planB;
  final String? motorRuta;
  final ClimaPedido? climaInfo;

  /// A qué estados se puede pasar desde el actual (lo calcula el backend).
  final List<String> siguientes;

  /// Cada paso que hizo el backend al crear el pedido. Vacía en pedidos viejos.
  final List<PasoTraza> traza;

  /// Qué contestó el modelo (ranking, reglas). Null en pedidos viejos.
  final DecisionMedio? decision;

  /// Con qué X-Request-ID e Idempotency-Key se creó.
  final PeticionInfo? peticion;

  /// En qué parada va dentro del recorrido de su vehículo (solo si no se ha entregado).
  final ParadaPedido? parada;

  /// La distancia con la que decidió el modelo y quién la midió.
  final num? distanciaKm;
  final String? distanciaFuente;

  /// Lo que se mandó: peso, medidas, frágil, refrigerado, valor, zona, tráfico, hora.
  final PaquetePedido? paquete;

  /// Si espera vehículo: su lugar en la cola (entre los que esperan el mismo medio).
  final LugarEnCola? enEspera;

  /// Registrado y sin vehículo: está en la cola de espera.
  bool get esperaVehiculo => estado == 'registrado' && vehiculo == null;

  factory PedidoDetalle.fromJson(Map<String, dynamic> json) {
    final rawHistorial = json['historial'];
    if (rawHistorial != null && rawHistorial is! List) {
      throw const FormatException('El historial del pedido no es valido.');
    }

    final rawPlan = json['plan'];
    final rawTarifa = json['tarifa'];
    final rawVehiculo = json['vehiculo'];
    final rawClimaInfo = json['clima_info'];
    if (rawVehiculo != null && rawVehiculo is! String) {
      throw const FormatException('El vehiculo asignado no es valido.');
    }
    if (rawClimaInfo != null && rawClimaInfo is! Map) {
      throw const FormatException('La informacion del clima no es valida.');
    }

    final planData = rawPlan is Map ? Map<String, dynamic>.from(rawPlan) : null;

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
      plan: planData == null ? null : PlanPedido.fromJson(planData),
      tarifa: rawTarifa is Map
          ? TarifaPedido.fromJson(Map<String, dynamic>.from(rawTarifa))
          : null,
      clima: _stringValue(json['clima']),
      planB: json['plan_b'] == true,
      motorRuta: _firstString([
        json['motor'],
        planData?['motor'],
        planData?['fuente'],
      ]),
      climaInfo: rawClimaInfo is Map
          ? ClimaPedido.fromJson(Map<String, dynamic>.from(rawClimaInfo))
          : null,
      siguientes: (json['siguientes'] is List ? json['siguientes'] as List : const [])
          .whereType<String>()
          .toList(),
      traza: (json['traza'] is List ? json['traza'] as List : const [])
          .whereType<Map>()
          .map((paso) => PasoTraza.fromJson(Map<String, dynamic>.from(paso)))
          .toList(),
      decision: json['decision'] is Map
          ? DecisionMedio.fromJson(Map<String, dynamic>.from(json['decision'] as Map))
          : null,
      peticion: json['peticion'] is Map
          ? PeticionInfo.fromJson(Map<String, dynamic>.from(json['peticion'] as Map))
          : null,
      parada: json['parada'] is Map
          ? ParadaPedido.fromJson(Map<String, dynamic>.from(json['parada'] as Map))
          : null,
      distanciaKm: _numericValue(json['distancia_km']),
      distanciaFuente: _firstString([json['distancia_fuente']]),
      paquete: json['paquete'] is Map
          ? PaquetePedido.fromJson(Map<String, dynamic>.from(json['paquete'] as Map))
          : null,
      enEspera: LugarEnCola.tryParse(json['en_espera']),
    );
  }
}

class ClimaPedido {
  const ClimaPedido({
    required this.vientoKmh,
    required this.rafagasKmh,
    required this.fuente,
    this.lluviaMm,
    this.hora,
    this.aviso,
  });

  final num? vientoKmh;
  final num? rafagasKmh;
  final num? lluviaMm;

  /// open-meteo, supuesto (el servicio no respondió) o manual.
  final String fuente;

  /// Para qué hora es el pronóstico, p. ej. "2026-12-11T14:00".
  final String? hora;

  /// Por qué se supuso el clima, cuando la fuente es "supuesto".
  final String? aviso;

  factory ClimaPedido.fromJson(Map<String, dynamic> json) {
    final rawDetalle = json['detalle'];
    final detalle = rawDetalle is Map
        ? Map<String, dynamic>.from(rawDetalle)
        : const <String, dynamic>{};
    return ClimaPedido(
      vientoKmh: _numericValue(detalle['viento_kmh']),
      rafagasKmh: _numericValue(detalle['rafagas_kmh']),
      lluviaMm: _numericValue(detalle['lluvia_mm']),
      fuente: _stringValue(json['fuente']),
      hora: _firstString([json['hora']]),
      aviso: _firstString([json['aviso']]),
    );
  }
}

/// Lugar de un pedido en la cola de espera: "2 de 5 que esperan camioneta".
class LugarEnCola {
  const LugarEnCola({required this.posicion, required this.de, required this.medio});

  final int posicion;
  final int de;
  final String medio;

  static LugarEnCola? tryParse(Object? json) {
    if (json is! Map || json['posicion'] is! num) return null;
    return LugarEnCola(
      posicion: (json['posicion'] as num).toInt(),
      de: json['de'] is num ? (json['de'] as num).toInt() : 0,
      medio: json['medio'] is String ? json['medio'] as String : '',
    );
  }
}

/// El paquete tal como se validó al crear el pedido.
class PaquetePedido {
  const PaquetePedido({
    this.pesoKg,
    this.largoCm,
    this.anchoCm,
    this.altoCm,
    this.volumenL,
    this.valorDeclaradoMxn,
    this.fragil = false,
    this.refrigerado = false,
    this.prioridad,
    this.zonaDestino,
    this.trafico,
    this.horaSalida,
  });

  final num? pesoKg;
  final num? largoCm;
  final num? anchoCm;
  final num? altoCm;
  final num? volumenL;
  final num? valorDeclaradoMxn;
  final bool fragil;
  final bool refrigerado;
  final String? prioridad;
  final String? zonaDestino;
  final String? trafico;
  final int? horaSalida;

  bool get tieneMedidas => largoCm != null && anchoCm != null && altoCm != null;

  factory PaquetePedido.fromJson(Map<String, dynamic> json) {
    // El backend guarda las casillas como 0/1 (o true/false en pedidos viejos).
    bool casilla(Object? v) => v == true || v == 1;
    return PaquetePedido(
      pesoKg: _numericValue(json['peso_kg']),
      largoCm: _numericValue(json['largo_cm']),
      anchoCm: _numericValue(json['ancho_cm']),
      altoCm: _numericValue(json['alto_cm']),
      volumenL: _numericValue(json['volumen_l']),
      valorDeclaradoMxn: _numericValue(json['valor_declarado_mxn']),
      fragil: casilla(json['fragil']),
      refrigerado: casilla(json['refrigerado']),
      prioridad: _firstString([json['prioridad']]),
      zonaDestino: _firstString([json['zona_destino']]),
      trafico: _firstString([json['trafico']]),
      horaSalida: json['hora_salida'] is num ? (json['hora_salida'] as num).toInt() : null,
    );
  }
}

/// Un paso de la traza: "rutas calculó el plan: 13 min (openrouteservice)" a los 115 ms.
class PasoTraza {
  const PasoTraza({
    required this.texto,
    required this.servicio,
    this.ms,
    this.hora,
  });

  final String texto;
  final String servicio;
  final num? ms;
  final String? hora;

  factory PasoTraza.fromJson(Map<String, dynamic> json) => PasoTraza(
    texto: _stringValue(json['texto']),
    servicio: _firstString([json['servicio']]) ?? 'pedidos',
    ms: _numericValue(json['ms']),
    hora: _firstString([json['hora']]),
  );
}

class OpcionMedio {
  const OpcionMedio({required this.medio, required this.confianza});

  final String medio;
  final double confianza;
}

/// Lo que contestó el servicio recomendar al elegir el medio.
class DecisionMedio {
  const DecisionMedio({
    required this.modelo,
    this.ranking = const [],
    this.preferido,
    this.corregidoPorReglas = false,
    this.alternativas = const [],
    this.planB = false,
    this.razon,
  });

  final String modelo;
  final List<OpcionMedio> ranking;
  final String? preferido;
  final bool corregidoPorReglas;

  /// Los medios que sí cumplen las reglas del negocio.
  final List<String> alternativas;
  final bool planB;
  final String? razon;

  /// Los medios que el modelo propuso pero las reglas no dejaron usar.
  List<String> get descartados => [
    for (final opcion in ranking)
      if (alternativas.isNotEmpty && !alternativas.contains(opcion.medio))
        opcion.medio,
  ];

  factory DecisionMedio.fromJson(Map<String, dynamic> json) {
    final rawRanking = json['ranking'];
    return DecisionMedio(
      modelo: _firstString([json['modelo']]) ?? '',
      ranking: [
        if (rawRanking is List)
          for (final item in rawRanking.whereType<Map>())
            if (item['medio'] is String && item['confianza'] is num)
              OpcionMedio(
                medio: item['medio'] as String,
                confianza: (item['confianza'] as num).toDouble(),
              ),
      ],
      preferido: _firstString([json['preferido_por_modelo']]),
      corregidoPorReglas: json['corregido_por_reglas'] == true,
      alternativas: (json['alternativas'] is List ? json['alternativas'] as List : const [])
          .whereType<String>()
          .toList(),
      planB: json['plan_b'] == true,
      razon: _firstString([json['razon']]),
    );
  }
}

class PeticionInfo {
  const PeticionInfo({this.id, this.idempotencyKey});

  /// X-Request-ID: con él se buscan los logs de todos los servicios.
  final String? id;
  final String? idempotencyKey;

  factory PeticionInfo.fromJson(Map<String, dynamic> json) => PeticionInfo(
    id: _firstString([json['id']]),
    idempotencyKey: _firstString([json['idempotency_key']]),
  );
}

class ParadaPedido {
  const ParadaPedido({
    required this.orden,
    required this.total,
    this.kmAcumulado,
    this.minAcumulado,
  });

  final int orden;
  final int total;
  final num? kmAcumulado;
  final num? minAcumulado;

  factory ParadaPedido.fromJson(Map<String, dynamic> json) => ParadaPedido(
    orden: json['orden'] is num ? (json['orden'] as num).toInt() : 0,
    total: json['total'] is num ? (json['total'] as num).toInt() : 0,
    kmAcumulado: _numericValue(json['km_acumulado']),
    minAcumulado: _numericValue(json['min_acumulado']),
  );
}

class PedidoEvento {
  const PedidoEvento({required this.estado, required this.fecha, this.por});

  final String estado;
  final String fecha;

  /// Quién hizo el cambio, p. ej. "Ana (repartidor)". Null en eventos viejos o sin sesión.
  final String? por;

  factory PedidoEvento.fromJson(Map<String, dynamic> json) => PedidoEvento(
    estado: _stringValue(json['estado']),
    fecha: _stringValue(json['fecha']),
    por: _firstString([json['por']]),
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
    this.fuente,
    this.aviso,
  });

  final CoordenadaPedido? origen;
  final CoordenadaPedido? destino;
  final List<CoordenadaPedido> trazo;
  final String? indicacion;
  final num? kilometros;
  final num? minutos;

  /// Con qué se calculó DE VERDAD: openrouteservice, dijkstra, estimado o linea_recta.
  final String? fuente;

  /// Por qué no se usó el motor pedido (p. ej. "ORS no respondió: se usó Dijkstra").
  final String? aviso;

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
      fuente: _firstString([json['fuente']]),
      aviso: _firstString([json['aviso']]),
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

String? _firstString(List<Object?> values) {
  for (final value in values) {
    if (value is String && value.trim().isNotEmpty) return value.trim();
  }
  return null;
}

double? _coordinateValue(Object? value) {
  if (value is! num || !value.toDouble().isFinite) return null;
  return value.toDouble();
}

num? _numericValue(Object? value) => value is num ? value : null;
