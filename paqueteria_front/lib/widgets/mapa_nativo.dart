import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../core/tema.dart';
import '../data/pedidos/models/pedido_detalle.dart';

/// Mapa para Android, iOS y escritorio (en web se usa Leaflet, ver leaflet_map_web.dart).
/// Antes aquí había solo un letrero de "disponible en web"; ahora es un mapa de verdad con
/// flutter_map y los mosaicos de OpenStreetMap.

const _mosaicos = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
const _paquete = 'mx.llevo.paqueteria_front';

LatLng _punto(CoordenadaPedido c) => LatLng(c.latitude, c.longitude);

Widget buildLeafletMap({
  required CoordenadaPedido origin,
  required CoordenadaPedido destination,
  required List<CoordenadaPedido> route,
  required String originLabel,
  required String originColor,
}) {
  final trazo = route.length >= 2
      ? route.map(_punto).toList()
      : [_punto(origin), _punto(destination)];
  return FlutterMap(
    options: MapOptions(
      initialCameraFit: CameraFit.coordinates(
        coordinates: [_punto(origin), _punto(destination), ...trazo],
        padding: const EdgeInsets.all(36),
        maxZoom: 17,
      ),
    ),
    children: [
      TileLayer(urlTemplate: _mosaicos, userAgentPackageName: _paquete),
      PolylineLayer(
        polylines: [
          Polyline(points: trazo, strokeWidth: 4, color: Tema.azul),
        ],
      ),
      MarkerLayer(
        markers: [
          Marker(
            point: _punto(origin),
            width: 34,
            height: 34,
            child: Tooltip(
              message: originLabel,
              child: Icon(Icons.place, size: 34, color: _color(originColor)),
            ),
          ),
          Marker(
            point: _punto(destination),
            width: 34,
            height: 34,
            child: const Tooltip(
              message: 'Destino',
              child: Icon(Icons.flag, size: 30, color: Tema.bien),
            ),
          ),
        ],
      ),
      SimpleAttributionWidget(source: const Text('OpenStreetMap')),
    ],
  );
}

Widget buildDestinationPicker({
  required CoordenadaPedido initialCenter,
  required ValueChanged<CoordenadaPedido> onSelected,
}) => _SelectorDestino(initialCenter: initialCenter, onSelected: onSelected);

class _SelectorDestino extends StatefulWidget {
  const _SelectorDestino({required this.initialCenter, required this.onSelected});

  final CoordenadaPedido initialCenter;
  final ValueChanged<CoordenadaPedido> onSelected;

  @override
  State<_SelectorDestino> createState() => _SelectorDestinoState();
}

class _SelectorDestinoState extends State<_SelectorDestino> {
  LatLng? _elegido;

  @override
  Widget build(BuildContext context) {
    return FlutterMap(
      options: MapOptions(
        initialCenter: _punto(widget.initialCenter),
        initialZoom: 13,
        onTap: (_, punto) {
          setState(() => _elegido = punto);
          widget.onSelected(
            CoordenadaPedido(latitude: punto.latitude, longitude: punto.longitude),
          );
        },
      ),
      children: [
        TileLayer(urlTemplate: _mosaicos, userAgentPackageName: _paquete),
        if (_elegido != null)
          MarkerLayer(
            markers: [
              Marker(
                point: _elegido!,
                width: 34,
                height: 34,
                child: const Icon(Icons.flag, size: 30, color: Tema.bien),
              ),
            ],
          ),
        SimpleAttributionWidget(source: const Text('OpenStreetMap')),
      ],
    );
  }
}

/// '#2857B2' -> Color. Si viene mal, rojo (como el marcador de Leaflet por defecto).
Color _color(String hex) {
  final limpio = hex.replaceFirst('#', '');
  final valor = int.tryParse(limpio, radix: 16);
  if (valor == null || limpio.length != 6) return Tema.mal;
  return Color(0xFF000000 | valor);
}
