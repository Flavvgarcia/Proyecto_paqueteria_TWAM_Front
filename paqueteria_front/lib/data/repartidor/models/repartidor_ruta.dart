import '../../pedidos/models/pedido_detalle.dart';

class RepartidorRuta {
  const RepartidorRuta({
    required this.servicio,
    required this.motor,
    required this.nota,
    required this.almacen,
    required this.posicion,
    required this.ocupacion,
    required this.paradas,
    required this.tramo,
    required this.vehiculo,
  });

  final String servicio;
  final String motor;
  final String? nota;
  final CoordenadaPedido? almacen;
  final PosicionRepartidor? posicion;
  final OcupacionRuta ocupacion;
  final List<ParadaRuta> paradas;
  final TramoRuta? tramo;
  final VehiculoRuta vehiculo;

  ParadaRuta? get pedidoActual {
    final ordered = paradas.where((stop) => stop.orden == 1);
    if (ordered.isNotEmpty) return ordered.first;
    if (paradas.isEmpty) return null;
    final sorted = [...paradas]..sort((a, b) => a.orden.compareTo(b.orden));
    return sorted.first;
  }

  factory RepartidorRuta.fromJson(Map<String, dynamic> json) {
    final rawPosition = json['posicion'];
    final rawOccupancy = json['ocupacion'];
    final rawStops = json['paradas'];
    final rawLeg = json['tramo'];
    final rawVehicle = json['vehiculo'];

    if (rawPosition != null && rawPosition is! Map) {
      throw const FormatException('La posicion del repartidor no es valida.');
    }
    if (rawOccupancy is! Map) {
      throw const FormatException('La ocupacion del vehiculo no es valida.');
    }
    if (rawStops is! List) {
      throw const FormatException('La lista de paradas no es valida.');
    }
    if (rawLeg != null && rawLeg is! Map) {
      throw const FormatException('El tramo de ruta no es valido.');
    }
    if (rawVehicle is! Map) {
      throw const FormatException('El vehiculo de la ruta no es valido.');
    }

    final rawStore = json['almacen'];
    if (rawStore != null && rawStore is! Map) {
      throw const FormatException('La ubicacion del almacen no es valida.');
    }

    return RepartidorRuta(
      servicio: _stringValue(json['servicio']),
      motor: _stringValue(json['motor']),
      nota: json['nota'] is String ? json['nota'] as String : null,
      almacen: CoordenadaPedido.tryParse(rawStore),
      posicion: PosicionRepartidor.fromJson(
        Map<String, dynamic>.from(rawPosition as Map? ?? const {}),
      ),
      ocupacion: OcupacionRuta.fromJson(
        Map<String, dynamic>.from(rawOccupancy),
      ),
      paradas: rawStops
          .map((item) => ParadaRuta.fromJson(_mapValue(item, 'parada')))
          .toList(),
      tramo: rawLeg is Map
          ? TramoRuta.fromJson(Map<String, dynamic>.from(rawLeg))
          : null,
      vehiculo: VehiculoRuta.fromJson(
        Map<String, dynamic>.from(rawVehicle),
      ),
    );
  }
}

class PosicionRepartidor {
  const PosicionRepartidor({
    required this.coordenada,
    required this.enAlmacen,
  });

  final CoordenadaPedido? coordenada;
  final bool enAlmacen;

  factory PosicionRepartidor.fromJson(Map<String, dynamic> json) =>
      PosicionRepartidor(
        coordenada: CoordenadaPedido.tryParse(json),
        enAlmacen: json['en_almacen'] == true,
      );
}

class OcupacionRuta {
  const OcupacionRuta({
    required this.kg,
    required this.litros,
    required this.pedidos,
    required this.maxKg,
    required this.maxLitros,
    required this.maxPedidos,
  });

  final num kg;
  final num litros;
  final int pedidos;
  final num maxKg;
  final num maxLitros;
  final int maxPedidos;

  factory OcupacionRuta.fromJson(Map<String, dynamic> json) => OcupacionRuta(
    kg: _numValue(json['kg']) ?? 0,
    litros: _numValue(json['litros']) ?? 0,
    pedidos: _intValue(json['pedidos']) ?? 0,
    maxKg: _numValue(json['max_kg']) ?? 0,
    maxLitros: _numValue(json['max_litros']) ?? 0,
    maxPedidos: _intValue(json['max_pedidos']) ?? 0,
  );
}

class VehiculoRuta {
  const VehiculoRuta({
    required this.clave,
    required this.estado,
    required this.tipo,
  });

  final String clave;
  final String estado;
  final String tipo;

  factory VehiculoRuta.fromJson(Map<String, dynamic> json) => VehiculoRuta(
    clave: _stringValue(json['clave']),
    estado: _stringValue(json['estado']),
    tipo: _stringValue(json['tipo']),
  );
}

class ParadaRuta {
  const ParadaRuta({
    required this.folio,
    required this.estado,
    required this.fragil,
    required this.refrigerado,
    required this.kg,
    required this.litros,
    required this.kmAcumulado,
    required this.minAcumulado,
    required this.orden,
    required this.prioridad,
    required this.zona,
    required this.totalMxn,
    required this.coordenada,
  });

  final String folio;
  final String estado;
  final bool fragil;
  final bool refrigerado;
  final num kg;
  final num litros;
  final num? kmAcumulado;
  final num? minAcumulado;
  final int orden;
  final String prioridad;
  final String zona;
  final num? totalMxn;
  final CoordenadaPedido? coordenada;

  factory ParadaRuta.fromJson(Map<String, dynamic> json) => ParadaRuta(
    folio: _stringValue(json['folio']),
    estado: _stringValue(json['estado']),
    fragil: _boolValue(json['fragil']),
    refrigerado: _boolValue(json['refrigerado']),
    kg: _numValue(json['kg'] ?? json['peso_kg']) ?? 0,
    litros: _numValue(json['litros']) ?? 0,
    kmAcumulado: _numValue(json['km_acumulado']),
    minAcumulado: _numValue(json['min_acumulado']),
    orden: _intValue(json['orden']) ?? 0,
    prioridad: _stringValue(json['prioridad']),
    zona: _stringValue(json['zona']),
    totalMxn: _numValue(json['total_mxn']),
    coordenada:
        CoordenadaPedido.tryParse(json['destino']) ??
        CoordenadaPedido.tryParse(json),
  );
}

class TramoRuta {
  const TramoRuta({
    required this.fuente,
    required this.hacia,
    required this.km,
    required this.minutos,
    required this.trazo,
    required this.indicacion,
  });

  final String fuente;
  final String hacia;
  final num? km;
  final num? minutos;
  final List<CoordenadaPedido> trazo;
  final String indicacion;

  factory TramoRuta.fromJson(Map<String, dynamic> json) {
    final rawTrace = json['trazo'];
    final trace = <CoordenadaPedido>[];
    if (rawTrace is List) {
      for (final item in rawTrace) {
        if (item is List && item.length >= 2) {
          final latitude = _numValue(item[0]);
          final longitude = _numValue(item[1]);
          if (latitude != null && longitude != null) {
            trace.add(
              CoordenadaPedido(
                latitude: latitude.toDouble(),
                longitude: longitude.toDouble(),
              ),
            );
          }
        }
      }
    }
    return TramoRuta(
      fuente: _stringValue(json['fuente']),
      hacia: _stringValue(json['hacia']),
      km: _numValue(json['km']),
      minutos: _numValue(json['minutos']),
      trazo: trace,
      indicacion: _stringValue(json['indicacion']),
    );
  }
}

String _stringValue(Object? value) => value is String ? value : '';

num? _numValue(Object? value) =>
    value is num && value.toDouble().isFinite ? value : null;

int? _intValue(Object? value) {
  if (value is int) return value;
  if (value is num && value == value.roundToDouble()) return value.toInt();
  return null;
}

bool _boolValue(Object? value) =>
    value == true || (value is num && value != 0);

Map<String, dynamic> _mapValue(Object? value, String field) {
  if (value is! Map) {
    throw FormatException('El campo "$field" debe ser un objeto.');
  }
  return Map<String, dynamic>.from(value);
}
