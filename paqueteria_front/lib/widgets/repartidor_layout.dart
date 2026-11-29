import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/operador_session.dart';
import 'admin_layout.dart';

class RepartidorLayout extends StatelessWidget {
  const RepartidorLayout({
    required this.currentRoute,
    required this.child,
    super.key,
  });

  final String currentRoute;
  final Widget child;

  void _navigate(BuildContext context, String route) {
    if (Scaffold.maybeOf(context)?.isDrawerOpen ?? false) {
      Navigator.of(context).pop();
    }
    context.go(route);
  }

  void _logout(BuildContext context) {
    OperadorSession.end();
    context.go('/repartidor/login');
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 820) {
          return Scaffold(
            backgroundColor: AdminLayout.canvas,
            body: SafeArea(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 220,
                    child: _RepartidorSidebar(
                      currentRoute: currentRoute,
                      onNavigate: (route) => _navigate(context, route),
                      onLogout: () => _logout(context),
                    ),
                  ),
                  Expanded(child: child),
                ],
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: AdminLayout.canvas,
          appBar: AppBar(
            backgroundColor: AdminLayout.canvas,
            title: const Text(
              'Llevo',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          drawer: Drawer(
            child: _RepartidorSidebar(
              currentRoute: currentRoute,
              onNavigate: (route) => _navigate(context, route),
              onLogout: () => _logout(context),
            ),
          ),
          body: child,
        );
      },
    );
  }
}

class _RepartidorSidebar extends StatelessWidget {
  const _RepartidorSidebar({
    required this.currentRoute,
    required this.onNavigate,
    required this.onLogout,
  });

  final String currentRoute;
  final ValueChanged<String> onNavigate;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AdminLayout.navy,
      padding: const EdgeInsets.fromLTRB(14, 20, 14, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => onNavigate('/repartidor/pedidos'),
            child: const Padding(
              padding: EdgeInsets.fromLTRB(8, 0, 8, 18),
              child: Row(
                children: [
                  Image(
                    image: AssetImage('assets/images/Logo_Llevo.png'),
                    width: 38,
                    height: 38,
                    fit: BoxFit.contain,
                  ),
                  SizedBox(width: 10),
                  Text(
                    'llevo',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(8, 0, 8, 22),
            child: Text(
              'Panel de repartidor',
              style: TextStyle(color: Color(0xFFB7C4D8), fontSize: 12),
            ),
          ),
          _CourierNavigationItem(
            icon: Icons.inventory_2_outlined,
            label: 'Pedidos',
            selected: currentRoute == '/repartidor/pedidos',
            onTap: () => onNavigate('/repartidor/pedidos'),
          ),
          const SizedBox(height: 8),
          _CourierNavigationItem(
            icon: Icons.local_shipping_outlined,
            label: 'Flota',
            selected: currentRoute == '/repartidor/flota',
            onTap: () => onNavigate('/repartidor/flota'),
          ),
          const Spacer(),
          const Row(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: Color(0xFFE9EDFF),
                child: Icon(Icons.person, color: AdminLayout.blue, size: 20),
              ),
              SizedBox(width: 10),
              Text(
                'Repartidor',
                style: TextStyle(
                  color: Color(0xFFDCE5F2),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: onLogout,
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFDCE5F2),
                padding: const EdgeInsets.only(left: 44, top: 2),
                minimumSize: Size.zero,
              ),
              child: const Text(
                'Cerrar sesión',
                style: TextStyle(
                  decoration: TextDecoration.underline,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CourierNavigationItem extends StatelessWidget {
  const _CourierNavigationItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFFE9EDFF) : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Row(
            children: [
              Icon(
                icon,
                size: 19,
                color: selected ? AdminLayout.blue : const Color(0xFFB7C4D8),
              ),
              const SizedBox(width: 10),
              Text(
                label,
                style: TextStyle(
                  color:
                      selected ? AdminLayout.blue : const Color(0xFFB7C4D8),
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
