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

La URL base de la API está configurada en `lib/core/api_client.dart` como
`http://localhost:8080`. En el emulador estándar de Android, `localhost` apunta
al propio emulador; para acceder a la máquina anfitriona, cambia la URL a
`http://10.0.2.2:8080`. En un dispositivo físico, configura una dirección IP
alcanzable desde ese dispositivo. Al ejecutar en navegador, la API también
debe permitir solicitudes desde el origen local de Flutter (CORS).

El dashboard de administración consulta `GET /metricas?dias=14` y permite
cambiar el periodo entre hoy, 7, 14, 30 y 90 días. La disponibilidad de las
métricas de flota depende de que el servicio de flota también responda.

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
│   ├── core/                  # Cliente HTTP y sesión del operador
│   ├── data/
│   │   ├── flota/
│   │   ├── operador/
│   │   ├── pedidos/
│   │   └── repartidor/        # Modelos, repositorios y servicios por dominio
│   ├── routes/                # Navegación y rutas de la aplicación
│   ├── screens/
│   │   ├── admin/
│   │   ├── auth/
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
