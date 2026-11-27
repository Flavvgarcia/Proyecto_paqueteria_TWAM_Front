import 'package:flutter/widgets.dart';

import '../data/pedidos/models/pedido_detalle.dart';
import 'leaflet_map_stub.dart'
    if (dart.library.js_interop) 'leaflet_map_web.dart'
    as platform_map;

class LeafletMap extends StatelessWidget {
  const LeafletMap({
    required this.origin,
    required this.destination,
    required this.route,
    super.key,
  });

  final CoordenadaPedido origin;
  final CoordenadaPedido destination;
  final List<CoordenadaPedido> route;

  @override
  Widget build(BuildContext context) => platform_map.buildLeafletMap(
    origin: origin,
    destination: destination,
    route: route,
  );
}
