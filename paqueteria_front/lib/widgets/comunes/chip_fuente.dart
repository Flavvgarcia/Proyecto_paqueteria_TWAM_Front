import 'package:flutter/material.dart';

import '../../core/tema.dart';

/// De dónde salió un dato: el chip pequeño que va junto a cada cifra del backend.
/// Si el dato vino de un respaldo (clima supuesto, ruta estimada), se pinta como aviso.
class Fuente {
  const Fuente({
    required this.etiqueta,
    required this.explicacion,
    this.esRespaldo = false,
  });

  final String etiqueta;
  final String explicacion;
  final bool esRespaldo;

  static Fuente de(String? fuente) => switch (fuente?.toLowerCase()) {
    'openrouteservice' || 'ors' => const Fuente(
      etiqueta: 'ORS',
      explicacion: 'Calculada con OpenRouteService: calles reales y su sentido.',
    ),
    'dijkstra' => const Fuente(
      etiqueta: 'Dijkstra',
      explicacion:
          'Calculada con nuestro propio Dijkstra sobre el mapa de calles de Morelia.',
    ),
    'estimado' => const Fuente(
      etiqueta: 'Estimado',
      explicacion:
          'Ningún motor de rutas respondió: distancia en línea recta por un factor de calle.',
      esRespaldo: true,
    ),
    'linea_recta' => const Fuente(
      etiqueta: 'Línea recta',
      explicacion: 'El dron vuela directo: no sigue calles.',
    ),
    'open-meteo' => const Fuente(
      etiqueta: 'Open-Meteo',
      explicacion: 'Pronóstico real de Open-Meteo para la hora de salida.',
    ),
    'supuesto' => const Fuente(
      etiqueta: 'Supuesto',
      explicacion:
          'El servicio de clima no respondió: se asumió el clima más prudente.',
      esRespaldo: true,
    ),
    'manual' => const Fuente(
      etiqueta: 'Manual',
      explicacion: 'Lo escribió quien creó el pedido.',
    ),
    null || '' => const Fuente(
      etiqueta: 'Sin dato',
      explicacion: 'El backend no dijo de dónde salió este dato.',
      esRespaldo: true,
    ),
    final String otra => Fuente(etiqueta: otra, explicacion: 'Fuente: $otra'),
  };
}

class ChipFuente extends StatelessWidget {
  const ChipFuente(this.fuente, {this.prefijo, super.key});

  final String? fuente;

  /// Texto antes de la fuente, p. ej. "calculada con".
  final String? prefijo;

  @override
  Widget build(BuildContext context) {
    final datos = Fuente.de(fuente);
    final color = datos.esRespaldo ? Tema.aviso : Tema.azul;
    final fondo = datos.esRespaldo ? Tema.avisoFondo : Tema.infoFondo;
    return Tooltip(
      message: datos.explicacion,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: fondo,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              datos.esRespaldo ? Icons.warning_amber_rounded : Icons.memory,
              size: 13,
              color: color,
            ),
            const SizedBox(width: 4),
            Text(
              prefijo == null ? datos.etiqueta : '$prefijo ${datos.etiqueta}',
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
