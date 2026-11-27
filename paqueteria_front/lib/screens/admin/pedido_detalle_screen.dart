import 'package:flutter/material.dart';

import '../../widgets/admin_layout.dart';

class PedidoDetalleScreen extends StatelessWidget {
  const PedidoDetalleScreen({required this.folio, super.key});

  final String folio;

  @override
  Widget build(BuildContext context) {
    return AdminLayout(
      currentRoute: '/envios',
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pedido $folio',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: const Color(0xFF171D3C),
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 24),
            const Text('Aqui van los detalles'),
          ],
        ),
      ),
    );
  }
}
