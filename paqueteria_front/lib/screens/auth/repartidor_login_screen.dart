import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/operador_session.dart';
import '../../data/operador/service/operador_service.dart';

class RepartidorLoginScreen extends StatefulWidget {
  const RepartidorLoginScreen({super.key});

  @override
  State<RepartidorLoginScreen> createState() => _RepartidorLoginScreenState();
}

class _RepartidorLoginScreenState extends State<RepartidorLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _claveController = TextEditingController();
  final _service = OperadorService();
  bool _submitting = false;
  bool _obscureClave = true;
  String? _error;

  @override
  void dispose() {
    _claveController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;

    setState(() {
      _submitting = true;
      _error = null;
    });

    final clave = _claveController.text.trim();
    try {
      final valid = await _service.validarClave(clave);
      if (!mounted) return;
      if (!valid) {
        setState(() => _error = 'Clave de operador incorrecta.');
        return;
      }

      OperadorSession.start(clave);
      context.go('/repartidor/pedidos');
    } on DioException catch (error) {
      if (!mounted) return;
      if (error.response?.statusCode == 403) {
        final response = error.response?.data;
        final message = response is Map && response['error'] is String
            ? response['error'] as String
            : 'Clave de operador incorrecta.';
        setState(() => _error = message);
      } else if (error.response?.statusCode != null) {
        setState(() => _error = 'Error HTTP ${error.response!.statusCode}.');
      } else if (error.type == DioExceptionType.connectionError) {
        setState(() => _error = 'No se pudo conectar con el servidor.');
      } else {
        setState(() => _error = 'No se pudo validar la clave de operador.');
      }
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final showBrandPanel = constraints.maxWidth >= 760;
          return Row(
            children: [
              if (showBrandPanel)
                Expanded(
                  flex: 11,
                  child: Container(
                    color: const Color(0xFF1E355D),
                    padding: const EdgeInsets.fromLTRB(36, 46, 28, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Image(
                              image: AssetImage('assets/images/Logo_Llevo.png'),
                              width: 46,
                              height: 46,
                            ),
                            SizedBox(width: 14),
                            Text(
                              'llevo',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 31,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -1,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 60),
                        Text(
                          'Tus entregas,\nsiempre en ruta',
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                height: 1.05,
                              ),
                        ),
                        const SizedBox(height: 16),
                        const SizedBox(
                          width: 360,
                          child: Text(
                            'Accede a tus pedidos y consulta tus rutas del día.',
                            style: TextStyle(
                              color: Color(0xFFD5DEEC),
                              fontSize: 14,
                              height: 1.5,
                            ),
                          ),
                        ),
                        const Spacer(),
                        const _CourierRouteDecoration(),
                      ],
                    ),
                  ),
                ),
              Expanded(
                flex: 10,
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 28,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 430),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton.icon(
                                onPressed: _submitting
                                    ? null
                                    : () => context.go('/login'),
                                icon: const Icon(Icons.arrow_back, size: 20),
                                label: const Text('Volver'),
                              ),
                            ),
                            const SizedBox(height: 24),
                            Text(
                              'Inicio de sesión del repartidor',
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineSmall
                                  ?.copyWith(
                                    color: const Color(0xFF173247),
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Ingresa tu clave de operador para continuar.',
                              style: TextStyle(
                                color: Color(0xFF657782),
                                fontSize: 14,
                                height: 1.45,
                              ),
                            ),
                            const SizedBox(height: 24),
                            const Text(
                              'Clave de operador',
                              style: TextStyle(
                                color: Color(0xFF173247),
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 7),
                            TextFormField(
                              controller: _claveController,
                              enabled: !_submitting,
                              obscureText: _obscureClave,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _submit(),
                              validator: (value) =>
                                  value == null || value.trim().isEmpty
                                  ? 'Ingresa tu clave de operador.'
                                  : null,
                              style: const TextStyle(
                                fontSize: 14,
                                color: Color(0xFF173247),
                              ),
                              decoration: InputDecoration(
                                hintText: 'Clave de operador',
                                hintStyle: const TextStyle(
                                  color: Color(0xFF657782),
                                  fontSize: 14,
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 15,
                                ),
                                suffixIcon: IconButton(
                                  tooltip: _obscureClave
                                      ? 'Mostrar clave'
                                      : 'Ocultar clave',
                                  onPressed: _submitting
                                      ? null
                                      : () => setState(
                                          () => _obscureClave = !_obscureClave,
                                        ),
                                  icon: Icon(
                                    _obscureClave
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                ),
                                border: _inputBorder(),
                                enabledBorder: _inputBorder(),
                                focusedBorder: _inputBorder(
                                  color: const Color(0xFF2F5DB3),
                                  width: 1.5,
                                ),
                              ),
                            ),
                            if (_error != null) ...[
                              const SizedBox(height: 14),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFE3DF),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  _error!,
                                  style: const TextStyle(
                                    color: Color(0xFFC63827),
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 20),
                            SizedBox(
                              height: 52,
                              child: FilledButton(
                                onPressed: _submitting ? null : _submit,
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFF2F5DB3),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(11),
                                  ),
                                  textStyle: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                child: _submitting
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text('Iniciar sesión'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

OutlineInputBorder _inputBorder({
  Color color = const Color(0xFFDCE3F2),
  double width = 1,
}) {
  return OutlineInputBorder(
    borderRadius: BorderRadius.circular(11),
    borderSide: BorderSide(color: color, width: width),
  );
}

class _CourierRouteDecoration extends StatelessWidget {
  const _CourierRouteDecoration();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 100,
      width: double.infinity,
      child: CustomPaint(painter: _CourierRoutePainter()),
    );
  }
}

class _CourierRoutePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(12, 72)
      ..cubicTo(size.width * .2, 72, size.width * .27, 15, size.width * .5, 27)
      ..cubicTo(size.width * .7, 39, size.width * .72, 76, size.width - 40, 38);
    final paint = Paint()
      ..color = const Color(0xFFB7C4DC)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;

    for (final metric in path.computeMetrics()) {
      for (double distance = 0; distance < metric.length; distance += 8) {
        canvas.drawPath(metric.extractPath(distance, distance + 3), paint);
      }
    }
    canvas.drawCircle(const Offset(12, 72), 13, Paint()..color = Colors.white);
    canvas.drawCircle(
      Offset(size.width - 40, 38),
      6,
      Paint()..color = const Color(0xFF6EC3FF),
    );
    canvas.drawCircle(
      Offset(size.width - 40, 38),
      3,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
