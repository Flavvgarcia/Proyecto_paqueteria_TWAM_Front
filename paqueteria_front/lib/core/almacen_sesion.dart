// Dónde se guarda la sesión: en el navegador (localStorage) cuando la app corre en web, y solo
// en memoria en las demás plataformas. Mismo patrón que leaflet_map.dart (importación condicional).
export 'almacen_sesion_memoria.dart'
    if (dart.library.js_interop) 'almacen_sesion_web.dart';
