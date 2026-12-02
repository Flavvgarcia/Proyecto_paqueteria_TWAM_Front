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
  required String originLabel,
  required String originColor,
}) {
  return _LeafletMapView(
    origin: origin,
    destination: destination,
    route: route,
    originLabel: originLabel,
    originColor: originColor,
  );
}

Widget buildDestinationPicker({
  required CoordenadaPedido initialCenter,
  required ValueChanged<CoordenadaPedido> onSelected,
}) {
  return _LeafletDestinationPickerView(
    initialCenter: initialCenter,
    onSelected: onSelected,
  );
}

class _LeafletMapView extends StatefulWidget {
  const _LeafletMapView({
    required this.origin,
    required this.destination,
    required this.route,
    required this.originLabel,
    required this.originColor,
  });

  final CoordenadaPedido origin;
  final CoordenadaPedido destination;
  final List<CoordenadaPedido> route;
  final String originLabel;
  final String originColor;

  @override
  State<_LeafletMapView> createState() => _LeafletMapViewState();
}

class _LeafletMapViewState extends State<_LeafletMapView> {
  late final String _viewType;
  late final web.HTMLIFrameElement _frame;

  @override
  void initState() {
    super.initState();
    _viewType = 'leaflet-map-${_nextMapId++}';
    _frame = web.HTMLIFrameElement()
      ..srcdoc = _leafletDocument().toJS
      ..style.border = '0'
      ..style.display = 'block'
      ..style.height = '100%'
      ..style.width = '100%';
    ui_web.platformViewRegistry.registerViewFactory(
      _viewType,
      (int viewId) => _frame,
    );
  }

  @override
  void didUpdateWidget(covariant _LeafletMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.origin != widget.origin ||
        oldWidget.destination != widget.destination ||
        oldWidget.route != widget.route ||
        oldWidget.originLabel != widget.originLabel ||
        oldWidget.originColor != widget.originColor) {
      _frame.srcdoc = _leafletDocument().toJS;
    }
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
    final originLabel = jsonEncode(widget.originLabel);
    final originColor = jsonEncode(widget.originColor);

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
    const originLabel = $originLabel;
    const originColor = $originColor;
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
      radius: 8, color: originColor, fillColor: originColor, fillOpacity: 1
    }).bindPopup(originLabel).addTo(map);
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

class _LeafletDestinationPickerView extends StatefulWidget {
  const _LeafletDestinationPickerView({
    required this.initialCenter,
    required this.onSelected,
  });

  final CoordenadaPedido initialCenter;
  final ValueChanged<CoordenadaPedido> onSelected;

  @override
  State<_LeafletDestinationPickerView> createState() =>
      _LeafletDestinationPickerViewState();
}

class _LeafletDestinationPickerViewState
    extends State<_LeafletDestinationPickerView> {
  late final String _viewType;
  late final web.HTMLIFrameElement _frame;
  late final web.EventListener _messageListener;

  @override
  void initState() {
    super.initState();
    _viewType = 'leaflet-destination-picker-${_nextMapId++}';
    _frame = web.HTMLIFrameElement()
      ..srcdoc = _pickerDocument().toJS
      ..style.border = '0'
      ..style.display = 'block'
      ..style.height = '100%'
      ..style.width = '100%';

    _messageListener = ((web.Event event) {
      final message = event as web.MessageEvent;
      if (message.source != _frame.contentWindow) return;
      final data = message.data.dartify();
      if (data is! Map ||
          data['type'] != 'destination-selected' ||
          data['lat'] is! num ||
          data['lng'] is! num) {
        return;
      }
      final latitude = (data['lat'] as num).toDouble();
      final longitude = (data['lng'] as num).toDouble();
      if (!latitude.isFinite ||
          !longitude.isFinite ||
          latitude < -90 ||
          latitude > 90 ||
          longitude < -180 ||
          longitude > 180) {
        return;
      }
      widget.onSelected(
        CoordenadaPedido(latitude: latitude, longitude: longitude),
      );
    }).toJS;
    web.window.addEventListener('message', _messageListener);

    ui_web.platformViewRegistry.registerViewFactory(
      _viewType,
      (int viewId) => _frame,
    );
  }

  @override
  void dispose() {
    web.window.removeEventListener('message', _messageListener);
    super.dispose();
  }

  String _pickerDocument() {
    final center = jsonEncode([
      widget.initialCenter.latitude,
      widget.initialCenter.longitude,
    ]);

    return '''
<!DOCTYPE html>
<html>
<head>
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <link rel="stylesheet" href="https://unpkg.com/leaflet@1.9.4/dist/leaflet.css">
  <style>
    html, body, #map { width: 100%; height: 100%; margin: 0; }
    .destination-pin {
      width: 20px; height: 20px; border: 3px solid white;
      border-radius: 50%; background: #22C55E;
      box-shadow: 0 1px 5px rgba(0,0,0,.45);
    }
  </style>
  <script src="https://unpkg.com/leaflet@1.9.4/dist/leaflet.js"></script>
</head>
<body>
  <div id="map"></div>
  <script>
    const center = $center;
    const map = L.map('map', { scrollWheelZoom: true }).setView(center, 13);
    L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
      maxZoom: 19,
      attribution: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors'
    }).addTo(map);
    const destinationIcon = L.divIcon({
      className: '',
      html: '<div class="destination-pin"></div>',
      iconSize: [26, 26],
      iconAnchor: [13, 13]
    });
    let marker;
    function selectDestination(point) {
      if (!marker) {
        marker = L.marker(point, {
          icon: destinationIcon,
          draggable: true
        }).addTo(map);
        marker.on('dragend', () => selectDestination(marker.getLatLng()));
      } else {
        marker.setLatLng(point);
      }
      window.parent.postMessage({
        type: 'destination-selected',
        lat: point.lat,
        lng: point.lng
      }, '*');
    }
    map.on('click', event => selectDestination(event.latlng));
  </script>
</body>
</html>
''';
  }

  @override
  Widget build(BuildContext context) => HtmlElementView(viewType: _viewType);
}
