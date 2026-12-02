import 'package:flutter/material.dart';

import '../data/pedidos/models/pedido_detalle.dart';

Widget buildLeafletMap({
  required CoordenadaPedido origin,
  required CoordenadaPedido destination,
  required List<CoordenadaPedido> route,
  required String originLabel,
  required String originColor,
}) {
  return const ColoredBox(
    color: Color(0xFFE9EDF5),
    child: Center(
      child: Text('El mapa Leaflet esta disponible en Flutter Web.'),
    ),
  );
}

Widget buildDestinationPicker({
  required CoordenadaPedido initialCenter,
  required ValueChanged<CoordenadaPedido> onSelected,
}) {
  return const ColoredBox(
    color: Color(0xFFE9EDF5),
    child: Center(
      child: Text('La selección del destino está disponible en Flutter Web.'),
    ),
  );
}
