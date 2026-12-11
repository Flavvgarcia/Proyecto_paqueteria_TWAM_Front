# Llevo — Frontend

Aplicación Flutter para la plataforma de pedidos y entregas Llevo. Permite
gestionar envíos y flota, además de consultar pedidos y rutas desde la vista
del repartidor. La recomendación del vehículo se solicita a la API; el
frontend envía los datos del paquete y el modelo seleccionado (por ejemplo,
`arbol`) y muestra la respuesta.

## Requisitos

- Flutter SDK compatible con la restricción del proyecto (`^3.13.5` en
  `pubspec.yaml`).
- Un navegador compatible, como Chrome, o un emulador/dispositivo configurado.
- La API del proyecto ejecutándose en `http://localhost:8080` para utilizar las
  funciones que requieren datos del servidor.

Comprueba la instalación de Flutter con:

```bash
flutter doctor
```

## Ejecutar el proyecto

Desde la carpeta del repositorio:

```bash
cd paqueteria_front
flutter pub get
flutter run -d chrome
```

También puedes iniciar la app con `flutter run` y elegir uno de los
dispositivos disponibles. Para ver los dispositivos detectados:

```bash
flutter devices
```

La URL base de la API se lee del archivo `.env` (no se sube a git). Créalo en
`paqueteria_front/.env` con:

```env
URL_BACKEND=http://localhost:8080
```

Sin ese archivo la app no arranca. En el emulador estándar de Android,
`localhost` apunta al propio emulador; para acceder a la máquina anfitriona usa
`URL_BACKEND=http://10.0.2.2:8080`. En un dispositivo físico, configura una dirección IP
alcanzable desde ese dispositivo. Al ejecutar en navegador, la API también
debe permitir solicitudes desde el origen local de Flutter (CORS).

El dashboard de administración consulta `GET /metricas?dias=14` y permite
cambiar el periodo entre hoy, 7, 14, 30 y 90 días. La disponibilidad de las
métricas de flota depende de que el servicio de flota también responda.

## Inicio de sesión y roles

El login es real: el backend guarda usuarios con contraseña cifrada y entrega
un token de sesión (`POST /auth/login`). El front lo manda en cada petición
como `Authorization: Bearer <token>` y lo guarda en el navegador para no perder
la sesión al recargar. Si el backend responde 401 (sesión vencida), la app
cierra la sesión y regresa al login.

| Rol | Entra a | Puede |
|---|---|---|
| Administrador | `/dashboard` | todo: envíos, flota, rutas, cambiar cualquier estado |
| Repartidor | `/repartidor/ruta/<su vehículo>` | ver solo su ruta, despachar y marcar entregado |
| Cliente | `/mis-pedidos` | crear envíos, ver los suyos y cancelarlos mientras no salgan |

"Crear cuenta" siempre crea un cliente. Al primer administrador lo crea el
backend con `ADMIN_EMAIL`/`ADMIN_PASSWORD` de su `.env` (o con
`docker compose exec pedidos python crear_usuario.py`), y él da de alta a los
repartidores. Las rutas están protegidas en `lib/routes/app_routes.dart`: si
alguien escribe una URL que no le toca, lo manda a su pantalla de inicio.

## Rediseño: información en tres capas

Cada pantalla responde primero **qué pasó**, después **por qué** y al final **cómo se calculó**.
El detalle del pedido (`lib/screens/admin/pedido_detalle_screen.dart`) es la primera pantalla
con este diseño:

1. **Estado:** línea de tiempo con hora y quién hizo cada cambio, vehículo y número de parada.
2. **Por qué así:** cuatro tarjetas iguales (medio, ruta, clima y tarifa). Cada cifra lleva un
   chip con su fuente (ORS, Dijkstra, estimado, Open-Meteo, supuesto, manual); los respaldos se
   pintan en color de aviso. La tarjeta de medio muestra el ranking del modelo y qué medios
   descartaron las reglas del negocio.
3. **Cómo se calculó:** los pasos que hizo el backend al crear el pedido, con el servicio y los
   milisegundos de cada uno, más el X-Request-ID y la Idempotency-Key (se pueden copiar).

Las demás pantallas siguen la misma idea:

- **Repartidor:** el mapa arriba, la parada actual con una sola acción grande, y al final
  "Cómo se calculó esta ruta" (motor real del tramo, orden de paradas con 2-opt y el selector
  para probar Dijkstra u ORS).
- **Cliente:** "Mis pedidos" abre el **seguimiento** de cada pedido (`/seguimiento/<folio>`):
  dónde va, cuándo llega, el mapa, por qué va en ese medio en una frase y lo que paga.
- **Sistema** (solo admin, `/sistema`): salud de los 7 servicios con su tiempo de respuesta,
  comparador de Dijkstra contra ORS, buscador por X-Request-ID y gestión de usuarios
  (alta de repartidores, restablecer contraseñas, desactivar cuentas).
- **Dashboard:** en cuatro secciones: negocio, decisiones del modelo, cómo se calculó y flota.
- **Asistente:** debajo de cada respuesta dice qué intención entendió y con qué confianza.

### Mapa en todas las plataformas

En web se usa Leaflet (`leaflet_map_web.dart`). En Android, iOS y escritorio se usa
[flutter_map](https://pub.dev/packages/flutter_map) con mosaicos de OpenStreetMap
(`mapa_nativo.dart`). Después de jalar estos cambios corre `flutter pub get`.

Los colores y estilos viven en `lib/core/tema.dart`, y las piezas reutilizables en
`lib/widgets/comunes/` (`ChipFuente`, `LineaDeEstado`, `TarjetaDecision`, `TrazaPanel`).

## Pruebas

Ejecuta las pruebas desde `paqueteria_front`:

```bash
flutter test
```

## Estructura del proyecto

```text
paqueteria_front/
├── assets/
│   └── images/                # Logos e imágenes de la aplicación
├── lib/
│   ├── core/                  # Cliente HTTP y sesión (token + usuario)
│   ├── data/
│   │   ├── asistente/
│   │   ├── auth/              # Login, registro y usuario con sesión
│   │   ├── flota/
│   │   ├── pedidos/
│   │   └── repartidor/        # Modelos, repositorios y servicios por dominio
│   ├── routes/                # Navegación y rutas de la aplicación
│   ├── screens/
│   │   ├── admin/
│   │   ├── auth/
│   │   ├── cliente/           # Mis pedidos
│   │   └── repartidor/        # Pantallas por rol
│   ├── widgets/               # Componentes reutilizables y mapas
│   └── main.dart              # Punto de entrada y configuración de la app
├── test/                      # Pruebas unitarias
├── android/                   # Configuración de Android
├── ios/                       # Configuración de iOS
├── web/                       # Configuración de Flutter Web
├── windows/, linux/, macos/   # Configuración de escritorio
├── pubspec.yaml               # Dependencias, versión de Dart y recursos
└── README.md
```

## Arquitectura: MVVM en Flutter

MVVM (Model–View–ViewModel) separa la interfaz, el estado/presentación y los
datos para que cada parte tenga una responsabilidad clara:

- **Model:** representa los datos y conceptos del negocio. En este proyecto,
  los modelos de pedidos, flota y rutas están en `lib/data/*/models/`.
- **View:** muestra la información y captura las interacciones. Corresponde a
  las pantallas de `lib/screens/` y los componentes de `lib/widgets/`.
- **ViewModel:** mantiene el estado que necesita una vista (por ejemplo,
  cargando, error o datos), atiende las acciones del usuario y coordina las
  llamadas a la capa de datos. No debería contener widgets ni detalles HTTP.

El flujo esperado es:

```text
View (Screen/Widget) ⇄ ViewModel → Service/Repository → API
```

### Cómo se refleja en este proyecto

El código sigue una separación **inspirada en MVVM**, pero todavía no tiene
clases `ViewModel` dedicadas. Varias pantallas `StatefulWidget` mantienen su
estado con `setState` y llaman a los servicios. La capa de datos sí está
separada: los servicios coordinan operaciones, los repositorios realizan las
peticiones HTTP y los modelos convierten las respuestas JSON.

Por ejemplo, los pedidos se organizan en `lib/data/pedidos/models/`,
`lib/data/pedidos/repository/` y `lib/data/pedidos/service/`; las pantallas que
los presentan están en `lib/screens/admin/` y `lib/screens/repartidor/`.
`lib/core/api_client.dart` centraliza la configuración de Dio y la URL base.

Para adoptar MVVM de forma más estricta, se pueden extraer de las pantallas los
estados y acciones a ViewModels y hacer que la View observe sus cambios. Así,
la interfaz queda enfocada en dibujar y reaccionar a eventos, mientras que el
ViewModel prepara el estado que se presenta.

La selección o recomendación del vehículo se integra mediante la API: Flutter
envía los datos del envío y el identificador del modelo elegido. La lógica del
árbol de decisión pertenece al backend, no a las pantallas Flutter.
