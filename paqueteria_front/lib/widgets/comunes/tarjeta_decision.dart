import 'package:flutter/material.dart';

import '../../core/tema.dart';

/// Tarjeta de la capa "por qué": un título con icono, el chip de la fuente a la derecha,
/// la cifra principal y debajo la explicación. Todas las tarjetas del detalle la usan,
/// así que medio, ruta, clima y tarifa se ven del mismo tamaño y en el mismo orden.
class TarjetaDecision extends StatelessWidget {
  const TarjetaDecision({
    required this.titulo,
    required this.icono,
    required this.child,
    this.fuente,
    this.cifra,
    this.subtitulo,
    this.aviso,
    super.key,
  });

  final String titulo;
  final IconData icono;

  /// El chip de origen (normalmente un ChipFuente).
  final Widget? fuente;

  /// El dato principal, grande: "Moto", "7.4 km", "$114".
  final String? cifra;
  final String? subtitulo;

  /// Si hubo un respaldo o algo raro, se explica aquí en color de aviso.
  final String? aviso;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: Tema.cajaTarjeta(
        colorBorde: aviso == null ? null : Tema.aviso.withValues(alpha: 0.35),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icono, size: 18, color: Tema.azul),
              const SizedBox(width: 8),
              Expanded(child: Text(titulo, style: Tema.tituloTarjeta)),
              if (fuente != null) fuente!,
            ],
          ),
          if (cifra != null) ...[
            const SizedBox(height: 12),
            Text(cifra!, style: Tema.cifra),
          ],
          if (subtitulo != null) ...[
            const SizedBox(height: 2),
            Text(subtitulo!, style: Tema.cuerpo),
          ],
          if (aviso != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Tema.avisoFondo,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.warning_amber_rounded, size: 16, color: Tema.aviso),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      aviso!,
                      style: const TextStyle(color: Tema.aviso, fontSize: 12.5),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

/// Una fila "etiqueta ........ valor" para desgloses (tarifa, clima).
class FilaDato extends StatelessWidget {
  const FilaDato(this.etiqueta, this.valor, {this.fuerte = false, super.key});

  final String etiqueta;
  final String valor;
  final bool fuerte;

  @override
  Widget build(BuildContext context) {
    final estilo = TextStyle(
      color: fuerte ? Tema.texto : Tema.textoMedio,
      fontSize: 13,
      fontWeight: fuerte ? FontWeight.w800 : FontWeight.w500,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(etiqueta, style: estilo)),
          Text(valor, style: estilo),
        ],
      ),
    );
  }
}
