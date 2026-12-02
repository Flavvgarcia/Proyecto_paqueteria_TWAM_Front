class PedidoCreateRequest {
  const PedidoCreateRequest({
    required this.pesoKg,
    required this.largoCm,
    required this.anchoCm,
    required this.altoCm,
    required this.valorDeclaradoMxn,
    required this.horaSalida,
    required this.fragil,
    required this.refrigerado,
    required this.prioridad,
    required this.zonaDestino,
    required this.trafico,
    required this.destinoLat,
    required this.destinoLng,
    required this.clima,
    required this.motor,
    required this.modelo,
  });

  final double pesoKg;
  final double largoCm;
  final double anchoCm;
  final double altoCm;
  final double valorDeclaradoMxn;
  final int horaSalida;
  final bool fragil;
  final bool refrigerado;
  final String prioridad;
  final String zonaDestino;
  final String trafico;
  final double destinoLat;
  final double destinoLng;
  final String clima;
  final String motor;
  final String modelo;

  Map<String, dynamic> toJson() => {
    'peso_kg': pesoKg,
    'largo_cm': largoCm,
    'ancho_cm': anchoCm,
    'alto_cm': altoCm,
    'valor_declarado_mxn': valorDeclaradoMxn,
    'hora_salida': horaSalida,
    'fragil': fragil ? 1 : 0,
    'refrigerado': refrigerado ? 1 : 0,
    'prioridad': prioridad,
    'zona_destino': zonaDestino,
    'trafico': trafico,
    'destino': {'lat': destinoLat, 'lng': destinoLng},
    'clima': clima,
    'motor': motor,
    'modelo': modelo,
  };
}
