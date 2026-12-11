import 'package:flutter/material.dart';

import '../../core/tema.dart';
import '../../data/pedidos/models/pedido_detalle.dart';

/// Registrado → En camino → Entregado, con la hora y quién hizo cada cambio.
/// Si se canceló, el último paso alcanzado se marca en rojo y dice "Cancelado".
class LineaDeEstado extends StatelessWidget {
  const LineaDeEstado({
    required this.estado,
    required this.historial,
    super.key,
  });

  final String estado;
  final List<PedidoEvento> historial;

  static const _pasos = ['registrado', 'en_camino', 'entregado'];

  @override
  Widget build(BuildContext context) {
    final cancelado = estado == 'cancelado';
    final eventos = {for (final e in historial) e.estado: e};
    // Hasta qué paso llegó (en un cancelado: el último antes de cancelarse).
    var alcanzado = 0;
    for (var i = 0; i < _pasos.length; i++) {
      if (eventos.containsKey(_pasos[i]) || _pasos[i] == estado) alcanzado = i;
    }
    if (eventos.isEmpty && !cancelado) alcanzado = _pasos.indexOf(estado).clamp(0, 2);

    final pasos = <Widget>[];
    for (var i = 0; i < _pasos.length; i++) {
      final hecho = i <= alcanzado;
      final esUltimo = i == alcanzado;
      final evento = eventos[_pasos[i]];
      if (cancelado && i == alcanzado + 1) {
        pasos.add(
          _Paso(
            titulo: 'Cancelado',
            evento: eventos['cancelado'],
            color: Tema.mal,
            icono: Icons.close,
            hecho: true,
          ),
        );
        break;
      }
      pasos.add(
        _Paso(
          titulo: _titulo(_pasos[i]),
          evento: evento,
          color: hecho ? (esUltimo && !cancelado ? Tema.azul : Tema.bien) : Tema.borde,
          icono: hecho ? Icons.check : Icons.circle_outlined,
          hecho: hecho,
        ),
      );
    }
    if (cancelado && alcanzado == _pasos.length - 1) {
      // Un entregado no se cancela, pero por si acaso no se pierde el evento.
      pasos.add(
        _Paso(
          titulo: 'Cancelado',
          evento: eventos['cancelado'],
          color: Tema.mal,
          icono: Icons.close,
          hecho: true,
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final enFila = constraints.maxWidth >= 520;
        final hijos = <Widget>[];
        for (var i = 0; i < pasos.length; i++) {
          hijos.add(enFila ? Expanded(child: pasos[i]) : pasos[i]);
          if (i < pasos.length - 1) {
            hijos.add(
              enFila
                  ? const SizedBox(
                      width: 28,
                      child: Divider(color: Tema.borde, thickness: 2),
                    )
                  : const SizedBox(height: 10),
            );
          }
        }
        return enFila
            ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: hijos)
            : Column(crossAxisAlignment: CrossAxisAlignment.start, children: hijos);
      },
    );
  }

  static String _titulo(String estado) => switch (estado) {
    'en_camino' => 'En camino',
    'entregado' => 'Entregado',
    _ => 'Registrado',
  };
}

class _Paso extends StatelessWidget {
  const _Paso({
    required this.titulo,
    required this.evento,
    required this.color,
    required this.icono,
    required this.hecho,
  });

  final String titulo;
  final PedidoEvento? evento;
  final Color color;
  final IconData icono;
  final bool hecho;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 13,
          backgroundColor: hecho ? color : Colors.white,
          child: Icon(icono, size: 15, color: hecho ? Colors.white : Tema.textoSuave),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titulo,
                style: TextStyle(
                  color: hecho ? Tema.texto : Tema.textoSuave,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (evento != null) ...[
                Text(evento!.fecha, style: Tema.etiqueta),
                if (evento!.por != null)
                  Text('por ${evento!.por}', style: Tema.etiqueta),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
