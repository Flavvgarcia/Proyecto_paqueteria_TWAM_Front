import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/operador_session.dart';

class RepartidorTopBar extends StatelessWidget {
  const RepartidorTopBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 66,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE1E6F2))),
      ),
      child: Row(
        children: [
          const Image(
            image: AssetImage('assets/images/Logo_Llevo.png'),
            width: 38,
            height: 38,
            fit: BoxFit.contain,
          ),
          const SizedBox(width: 8),
          const Text(
            'llevo',
            style: TextStyle(
              color: Color(0xFF2857B2),
              fontSize: 21,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Spacer(),
          TextButton(
            onPressed: () {
              OperadorSession.end();
              context.go('/repartidor/login');
            },
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFF526080),
            ),
            child: const Text('Cerrar sesión'),
          ),
          const SizedBox(width: 8),
          const CircleAvatar(
            radius: 17,
            backgroundColor: Color(0xFFE9EDFF),
            child: Text(
              'R',
              style: TextStyle(
                color: Color(0xFF2857B2),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
