import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/tema.dart';
import '../../data/pedidos/models/pedido_detalle.dart';

/// "Cómo se calculó": los pasos que hizo el backend para crear el pedido, en orden, cada uno
/// con el servicio que lo hizo y cuántos milisegundos llevaba la petición. Abajo, los IDs
/// con los que se rastrea (X-Request-ID en los logs, Idempotency-Key contra duplicados).
///
/// Plegado por defecto: es la capa 3, para quien quiera ver las tripas.
class TrazaPanel extends StatelessWidget {
  const TrazaPanel({
    required this.pasos,
    this.peticion,
    this.inicialmenteAbierto = false,
    super.key,
  });

  final List<PasoTraza> pasos;
  final PeticionInfo? peticion;
  final bool inicialmenteAbierto;

  @override
  Widget build(BuildContext context) {
    final total = pasos.isEmpty ? null : pasos.last.ms;
    final servicios = {for (final p in pasos) p.servicio};
    // Material (y no un Container con color): ExpansionTile usa un ListTile, y Flutter exige
    // un Material entre él y cualquier fondo de color, o lanza "ink splashes may be invisible".
    return Material(
      color: Tema.tarjeta,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Tema.radio),
        side: const BorderSide(color: Tema.borde),
      ),
      child: Theme(
        // Sin las líneas que ExpansionTile pone arriba y abajo.
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: inicialmenteAbierto,
          tilePadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
          leading: const Icon(Icons.account_tree_outlined, color: Tema.azul),
          title: const Text('Cómo se calculó', style: Tema.tituloTarjeta),
          subtitle: Text(
            pasos.isEmpty
                ? 'Este pedido es anterior a la traza: no se guardaron sus pasos.'
                : '${pasos.length} pasos en ${servicios.length} servicios'
                      '${total == null ? '' : ' · ${formatoNumero(total)} ms en total'}',
            style: Tema.cuerpo,
          ),
          children: [
            if (pasos.isNotEmpty) ...[
              Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  for (final s in servicios) _Leyenda(servicio: s),
                ],
              ),
              const SizedBox(height: 14),
              for (var i = 0; i < pasos.length; i++)
                _PasoFila(
                  paso: pasos[i],
                  numero: i + 1,
                  esUltimo: i == pasos.length - 1,
                  msAnterior: i == 0 ? 0 : pasos[i - 1].ms,
                ),
            ],
            if (peticion != null) ...[
              const Divider(height: 28),
              _Identificador(
                etiqueta: 'X-Request-ID',
                ayuda:
                    'El mismo ID viaja por todos los servicios. Búscalo en los logs: '
                    'docker compose logs | Select-String "<ID>"',
                valor: peticion!.id,
              ),
              const SizedBox(height: 8),
              _Identificador(
                etiqueta: 'Idempotency-Key',
                ayuda:
                    'Si esta misma clave llega dos veces (doble clic, red lenta), '
                    'no se crea otro pedido: se regresa este.',
                valor: peticion!.idempotencyKey,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Leyenda extends StatelessWidget {
  const _Leyenda({required this.servicio});

  final String servicio;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(radius: 4, backgroundColor: Tema.deServicio(servicio)),
        const SizedBox(width: 5),
        Text(servicio, style: Tema.etiqueta),
      ],
    );
  }
}

class _PasoFila extends StatelessWidget {
  const _PasoFila({
    required this.paso,
    required this.numero,
    required this.esUltimo,
    required this.msAnterior,
  });

  final PasoTraza paso;
  final int numero;
  final bool esUltimo;
  final num? msAnterior;

  @override
  Widget build(BuildContext context) {
    final color = Tema.deServicio(paso.servicio);
    // Lo que tardó ESTE paso: su marca menos la del anterior.
    final tardo = paso.ms != null && msAnterior != null ? paso.ms! - msAnterior! : null;
    final problema = RegExp(
      r'NO respondió|no disponible|plan B|falló|FALLÓ|rechazó|estimado|se asume',
    ).hasMatch(paso.texto);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 22,
            child: Column(
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 4),
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: problema ? Tema.aviso : color,
                    shape: BoxShape.circle,
                  ),
                ),
                if (!esUltimo)
                  Expanded(child: Container(width: 2, color: Tema.borde)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '${paso.servicio}  ',
                          style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                        TextSpan(
                          text: paso.texto,
                          style: TextStyle(
                            color: problema ? Tema.aviso : Tema.texto,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    [
                      'paso $numero',
                      if (paso.hora != null) paso.hora!,
                      if (paso.ms != null) 'a los ${formatoNumero(paso.ms!)} ms',
                      if (tardo != null && tardo > 0) '+${formatoNumero(tardo)} ms',
                    ].join(' · '),
                    style: Tema.etiqueta,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Identificador extends StatelessWidget {
  const _Identificador({
    required this.etiqueta,
    required this.ayuda,
    required this.valor,
  });

  final String etiqueta;
  final String ayuda;
  final String? valor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Tooltip(
          message: ayuda,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(etiqueta, style: Tema.etiqueta),
              const SizedBox(width: 4),
              const Icon(Icons.info_outline, size: 13, color: Tema.textoSuave),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: SelectableText(
            valor ?? 'no se mandó',
            style: Tema.mono,
            maxLines: 1,
          ),
        ),
        if (valor != null)
          IconButton(
            tooltip: 'Copiar',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.copy, size: 16),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: valor!));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('$etiqueta copiado')),
              );
            },
          ),
      ],
    );
  }
}
