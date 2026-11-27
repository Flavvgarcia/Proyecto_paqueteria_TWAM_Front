import 'dart:convert';
import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

import '../data/pedidos/models/pedido_detalle.dart';

int _nextMapId = 0;

Widget buildLeafletMap({
  required CoordenadaPedido origin,
  required CoordenadaPedido destination,
  required List<CoordenadaPedido> route,
}) {
  return _LeafletMapView(
    origin: origin,
    destination: destination,
    route: route,
  );
}

class _LeafletMapView extends StatefulWidget {
  const _LeafletMapView({
    required this.origin,
    required this.destination,
    required this.route,
  });

  final CoordenadaPedido origin;
  final CoordenadaPedido destination;
  final List<CoordenadaPedido> route;

  @override
  State<_LeafletMapView> createState() => _LeafletMapViewState();
}

class _LeafletMapViewState extends State<_LeafletMapView> {
  late final String _viewType;

  @override
  void initState() {
    super.initState();
    _viewType = 'leaflet-map-${_nextMapId++}';
    final frame = web.HTMLIFrameElement()
      ..srcdoc = _leafletDocument().toJS
      ..style.border = '0'
      ..style.display = 'block'
      ..style.height = '100%'
      ..style.width = '100%';
    ui_web.platformViewRegistry.registerViewFactory(
      _viewType,
      (int viewId) => frame,
    );
  }

  String _leafletDocument() {
    final origin = jsonEncode([
      widget.origin.latitude,
      widget.origin.longitude,
    ]);
    final destination = jsonEncode([
      widget.destination.latitude,
      widget.destination.longitude,
    ]);
    final route = jsonEncode(
      widget.route.map((point) => [point.latitude, point.longitude]).toList(),
    );

    return '''
<!DOCTYPE html>
<html>
<head>
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <link rel="stylesheet" href="https://unpkg.com/leaflet@1.9.4/dist/leaflet.css">
  <style>
    html, body, #map { width: 100%; height: 100%; margin: 0; }
  </style>
  <script src="https://unpkg.com/leaflet@1.9.4/dist/leaflet.js"></script>
</head>
<body>
  <div id="map"></div>
  <script>
    const origin = $origin;
    const destination = $destination;
    const route = $route;
    const map = L.map('map', { scrollWheelZoom: false });
    L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
      maxZoom: 19,
      attribution: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors'
    }).addTo(map);
    const routePoints = route.length > 1 ? route : [origin, destination];
    if (routePoints.length > 1) {
      L.polyline(routePoints, { color: '#2857B2', weight: 4, opacity: 0.8 }).addTo(map);
    }
    L.circleMarker(origin, {
      radius: 8, color: '#B42318', fillColor: '#EF4444', fillOpacity: 1
    }).bindPopup('Origen').addTo(map);
    L.circleMarker(destination, {
      radius: 8, color: '#087A50', fillColor: '#22C55E', fillOpacity: 1
    }).bindPopup('Destino').addTo(map);
    map.fitBounds(L.latLngBounds([origin, destination].concat(route)), {
      padding: [24, 24],
      maxZoom: 16
    });
  </script>
</body>
</html>
''';
  }

  @override
  Widget build(BuildContext context) => HtmlElementView(viewType: _viewType);
}
