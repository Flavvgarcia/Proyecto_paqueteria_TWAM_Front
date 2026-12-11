import 'package:flutter/material.dart';

/// Colores y medidas de toda la app, sacados del login (que es el estilo que se queda).
/// Antes cada pantalla repetía sus propios `Color(0xFF...)`; ahora todas leen de aquí.
abstract final class Tema {
  // Marca
  static const Color marino = Color(0xFF1C3156);
  static const Color azul = Color(0xFF2857B2);
  static const Color celeste = Color(0xFF6EC3FF);

  // Superficies
  static const Color fondo = Color(0xFFF4F5FA);
  static const Color tarjeta = Colors.white;
  static const Color borde = Color(0xFFE1E6F2);
  static const Color suave = Color(0xFFF0F3FA);

  // Texto
  static const Color texto = Color(0xFF171D3C);
  static const Color textoMedio = Color(0xFF526080);
  static const Color textoSuave = Color(0xFF687494);

  // Estados (siempre con icono o palabra al lado: el color nunca va solo)
  static const Color bien = Color(0xFF15945F);
  static const Color bienFondo = Color(0xFFDDF5EB);
  static const Color aviso = Color(0xFF9B5100);
  static const Color avisoFondo = Color(0xFFFFEBD6);
  static const Color mal = Color(0xFFC63827);
  static const Color malFondo = Color(0xFFFFE3DF);
  static const Color info = azul;
  static const Color infoFondo = Color(0xFFE9EDFF);

  // Un color por servicio del backend (para la traza y el panel Sistema)
  static const Map<String, Color> servicios = {
    'gateway': Color(0xFF526080),
    'pedidos': Color(0xFF2857B2),
    'recomendar': Color(0xFF7A4FD0),
    'rutas': Color(0xFF0E8A8A),
    'clima': Color(0xFF2F8FD8),
    'flota': Color(0xFFB0661A),
    'asistente': Color(0xFFB0397A),
  };

  static Color deServicio(String servicio) =>
      servicios[servicio] ?? textoMedio;

  static const double radio = 14;
  static const double espacio = 16;

  static BoxDecoration cajaTarjeta({Color? colorBorde}) => BoxDecoration(
    color: tarjeta,
    border: Border.all(color: colorBorde ?? borde),
    borderRadius: BorderRadius.circular(radio),
  );

  static const TextStyle titulo = TextStyle(
    color: texto,
    fontSize: 26,
    fontWeight: FontWeight.w800,
  );
  static const TextStyle tituloTarjeta = TextStyle(
    color: texto,
    fontSize: 15,
    fontWeight: FontWeight.w700,
  );
  static const TextStyle cifra = TextStyle(
    color: texto,
    fontSize: 22,
    fontWeight: FontWeight.w800,
  );
  static const TextStyle etiqueta = TextStyle(
    color: textoSuave,
    fontSize: 12,
    fontWeight: FontWeight.w600,
  );
  static const TextStyle cuerpo = TextStyle(color: textoMedio, fontSize: 13);
  static const TextStyle mono = TextStyle(
    color: textoMedio,
    fontSize: 12,
    fontFamily: 'monospace',
  );

  static ThemeData material() => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: azul, primary: azul),
    scaffoldBackgroundColor: fondo,
    dividerColor: borde,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: azul,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
  );
}

/// Formato corto de números: 7.0 -> "7", 7.25 -> "7.3".
String formatoNumero(num valor, {int decimales = 1}) {
  if (valor == valor.roundToDouble()) return valor.toInt().toString();
  return valor.toStringAsFixed(decimales);
}

/// "2026-12-11T14:00" o "2026-12-11 14:00:46" -> "14:00".
String soloHora(String? fecha) {
  if (fecha == null || fecha.length < 16) return fecha ?? '';
  return fecha.substring(11, 16);
}

/// Nombre bonito de cada medio de entrega.
String nombreMedio(String medio) => switch (medio) {
  'bicicleta' => 'Bicicleta',
  'moto' => 'Moto',
  'camioneta' => 'Camioneta',
  'dron' => 'Dron',
  _ => medio.isEmpty ? '—' : medio,
};

IconData iconoMedio(String medio) => switch (medio) {
  'bicicleta' => Icons.pedal_bike,
  'moto' => Icons.two_wheeler,
  'camioneta' => Icons.local_shipping_outlined,
  'dron' => Icons.flight,
  _ => Icons.inventory_2_outlined,
};

String nombrePrioridad(String? p) => switch (p) {
  'mismo_dia' => 'Mismo día',
  'express' => 'Express',
  'normal' => 'Normal',
  null || '' => '—',
  final String otra => otra,
};

String nombreZona(String? z) => switch (z) {
  'centro' => 'Centro',
  'residencial' => 'Residencial',
  'periferia' => 'Periferia',
  'rural' => 'Rural',
  null || '' => '—',
  final String otra => otra,
};

String nombreTrafico(String? t) => switch (t) {
  'bajo' => 'Bajo',
  'medio' => 'Medio',
  'alto' => 'Alto',
  null || '' => '—',
  final String otro => otro,
};
