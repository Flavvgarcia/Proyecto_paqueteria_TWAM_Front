import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/sesion.dart';
import '../data/auth/service/auth_service.dart';

class AdminLayout extends StatelessWidget {
  const AdminLayout({
    required this.currentRoute,
    required this.child,
    super.key,
  });

  final String currentRoute;
  final Widget child;

  static const Color navy = Color(0xFF1C3156);
  static const Color blue = Color(0xFF2857B2);
  static const Color canvas = Color(0xFFF4F5FA);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 820) {
          return Scaffold(
            backgroundColor: canvas,
            body: SafeArea(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 220,
                    child: _AdminSidebar(
                      currentRoute: currentRoute,
                      onNavigate: (route) => context.go(route),
                    ),
                  ),
                  Expanded(child: child),
                ],
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: canvas,
          appBar: AppBar(
            backgroundColor: canvas,
            title: const Text(
              'Llevo',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          drawer: Drawer(
            child: _AdminSidebar(
              currentRoute: currentRoute,
              onNavigate: (route) {
                Navigator.pop(context);
                context.go(route);
              },
            ),
          ),
          body: child,
        );
      },
    );
  }
}

class _AdminSidebar extends StatelessWidget {
  const _AdminSidebar({required this.currentRoute, required this.onNavigate});

  final String currentRoute;
  final ValueChanged<String> onNavigate;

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
            onTap: () => onNavigate('/dashboard'),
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
              'Panel de administración',
              style: TextStyle(color: Color(0xFFB7C4D8), fontSize: 12),
            ),
          ),
          _SidebarItem(
            icon: Icons.dashboard_outlined,
            label: 'Dashboard',
            selected: currentRoute == '/dashboard',
            onTap: () => onNavigate('/dashboard'),
          ),
          const SizedBox(height: 8),
          _SidebarItem(
            icon: Icons.inventory_2_outlined,
            label: 'Envíos',
            selected: currentRoute == '/envios',
            onTap: () => onNavigate('/envios'),
          ),
          const SizedBox(height: 8),
          _SidebarItem(
            icon: Icons.local_shipping_outlined,
            label: 'Flota (Vehículos)',
            selected: currentRoute == '/flota',
            onTap: () => onNavigate('/flota'),
          ),
          const SizedBox(height: 8),
          _SidebarItem(
            icon: Icons.monitor_heart_outlined,
            label: 'Sistema',
            selected: currentRoute == '/sistema',
            onTap: () => onNavigate('/sistema'),
          ),
          const Spacer(),
          Row(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: const Color(0xFFE9EDFF),
                child: Text(
                  Sesion.usuario?.inicial ?? 'A',
                  style: const TextStyle(
                    color: AdminLayout.blue,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  Sesion.usuario?.nombre ?? 'Administrador',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFDCE5F2),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () async {
                await AuthService().cerrarSesion();
                if (context.mounted) context.go('/login');
              },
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

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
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
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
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
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: selected
                        ? AdminLayout.blue
                        : const Color(0xFFB7C4D8),
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
