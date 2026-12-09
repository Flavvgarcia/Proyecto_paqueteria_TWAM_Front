# Revisión Técnica: Proyecto Llevo

Esta revisión se limita estrictamente a los fragmentos de código, configuración y contexto proporcionados. No se asume la existencia de archivos, variables de entorno ni reglas de negocio fuera de lo mostrado.

---

## Hallazgos de la revisión técnica

### 1. Indisponibilidad en tiempo de ejecución del modelo `bosque` (`modelo_bosque.joblib`)
* **Severidad:** Alta
* **Hecho comprobable:** 
  * En `pedidos/validacion.py`, `"bosque"` figura como una opción válida dentro de `OPCIONES["modelo"] = ["arbol", "bosque", "red"]`.
  * En `recomendar/app.py`, el endpoint `POST /sugerir` intenta cargar `CARPETA_MODELOS / "modelo_bosque.joblib"` (resuelto como `recomendar/modelo/modelo_bosque.joblib`). Si `ruta.exists()` es falso, devuelve un error HTTP `503` con el mensaje `"No esta el archivo modelo_bosque.joblib en recomendar/modelo/"`.
  * El contexto señala que el README del backend indica que `modelo_bosque.joblib` (~51 MB) no está incluido en el repositorio, a diferencia de `modelo_medios.joblib` y `modelo_red.joblib`.
* **Hipótesis:** Dado que `docker-compose.yml` construye el servicio `recomendar` desde `./recomendar` y el archivo pesa ~51 MB sin estar en el repositorio, es altamente probable que al construir la imagen Docker limpia el archivo no se copie al contenedor (a menos que exista un volumen montado o una descarga en el `Dockerfile` no visible en los fragmentos). Además, el código en `recomendar/app.py` comprueba existencia local (`CARPETA_MODELOS / archivo`), no descarga remota.
* **Riesgo:** Si el usuario en Flutter o en la interfaz web selecciona `"modelo": "bosque"`, la petición a `POST /sugerir` (o el flujo coordinado desde `POST /pedidos`) fallará con HTTP 503.
* **Verificación manual (5 min):** Revisar el `Dockerfile` de `./recomendar` para ver cómo se copian los modelos y ejecutar `docker compose exec recomendar ls -la /app/modelo` (o la ruta correspondiente dentro del contenedor) tras levantar el proyecto.

---

### 2. `baseUrl` fija en `http://localhost:8080` en el cliente HTTP de Flutter
* **Severidad:** Alta
* **Hecho comprobable:** 
  * En `lib/core/api_client.dart`, `Dio` tiene codificada de forma estática `baseUrl: 'http://localhost:8080'`.
  * El contexto indica que el README de Flutter advierte que un emulador Android puede requerir `http://10.0.2.2:8080` y un dispositivo físico requiere una dirección alcanzable en red.
* **Hipótesis:** No hay evidencia en el fragmento de `api_client.dart` de lectura dinámica mediante `--dart-define`, archivos `.env` o detección de plataforma (`Platform.isAndroid`, `kIsWeb`). Si se compila el APK con este archivo tal cual, la aplicación apuntará al bucle local del propio teléfono.
* **Riesgo:**
  * **En dispositivo físico y emulador Android:** `localhost` apunta al propio dispositivo/emulador, no a la máquina anfitriona donde corre Nginx en el puerto 8080, provocando fallos de conexión (`Connection refused` o timeout de 10 segundos).
  * **En Flutter Web:** Si la app web se sirve desde un puerto distinto al `8080` (por ejemplo, el servidor de desarrollo de Flutter) o desde otro host, `http://localhost:8080` cruzará orígenes (CORS). En el fragmento de `gateway/nginx.conf` no se observan cabeceras `Access-Control-Allow-Origin`.
* **Verificación manual (5 min):** Buscar referencias a `baseUrl` o `dio` en el repositorio de Flutter para confirmar si existe alguna sobrescritura en tiempo de ejecución. Probar una petición desde emulador/dispositivo real o revisar la consola de red del navegador en Flutter Web para detectar errores de conexión o CORS.

---

### 3. Divergencias y elementos no verificables en el contrato JSON (`Flutter` vs. `pedidos/validacion.py`)
* **Severidad:** Media
* **Hecho comprobable:**
  * **Coincidencias directas de claves (15 campos):** Flutter envía en `pedido_create_request.dart` las claves `peso_kg`, `largo_cm`, `ancho_cm`, `alto_cm`, `valor_declarado_mxn`, `hora_salida`, `fragil` (`1`/`0`), `refrigerado` (`1`/`0`), `prioridad`, `zona_destino`, `trafico`, `destino` (`{'lat': ..., 'lng': ...}`), `clima`, `motor` y `modelo`. Todas estas claves existen en los diccionarios/listas de `pedidos/validacion.py` (`NUMEROS`, `ENTEROS`, `CASILLAS`, `OPCIONES`, `OPCIONALES`).
  * **Campos opcionales omitidos por Flutter:** Flutter no envía `volumen_l` ni `distancia_km`. En `pedidos/validacion.py` ambos están en `OPCIONALES`, y los comentarios indican que `validar()` calcula el volumen si falta y exige `distancia_km` solo si no se manda `destino`.
  * **Campos y encabezados no verificables en los fragmentos:**
    1. La implementación interna de `validar(paquete)` no está incluida; solo sus constantes y un comentario resumen. No se puede confirmar qué valores exactos acepta `CASILLAS` (si valida `1`/`0` o booleanos) ni las reglas exactas de validación de `lat`/`lng` dentro de `destino`.
    2. Flutter envía el encabezado `Idempotency-Key`, pero el fragmento de `pedidos/app.py` (`crear()`) no muestra lectura ni manejo de `request.headers.get("Idempotency-Key")`.
    3. En `recomendar/app.py`, `POST /sugerir` exige la presencia de una lista `CAMPOS`, pero su definición no aparece en el fragmento.
* **Hipótesis:** Si el cliente Flutter envía `destino` con `lat` o `lng` nulos o fuera de rango, `validar()` rechazará la petición porque `distancia_km` no se envía como respaldo. Asimismo, si `pedidos/app.py` no procesa `Idempotency-Key` en otra capa (decorador o middleware no mostrado), reintentos desde Flutter podrían duplicar pedidos.
* **Riesgo:** Posibles rechazos HTTP 400 inesperados si los tipos en Dart (`double` vs `int` en `horaSalida` o `valorDeclaradoMxn`) o valores de `OPCIONES` (ej. mayúsculas/espacios en `prioridad` o `zona_destino`) no coinciden exactamente con las listas en minúsculas de `validacion.py`.
* **Verificación manual (5 min):** Inspeccionar el cuerpo completo de la función `validar()` en `pedidos/validacion.py` y buscar la palabra `Idempotency` en todo el repositorio del backend.

---

### 4. Arquitectura de interfaces: Flutter Web vs. páginas servidas por Nginx
* **Severidad:** Baja (Informativo / Arquitectónico)
* **Hecho comprobable:**
  * El contexto establece explícitamente que Flutter está en un repositorio separado del backend y que Nginx sirve archivos estáticos desde `./gateway/html` (`/usr/share/nginx/html` con `index index.html` en `location /`).
  * En `gateway/nginx.conf`, Nginx actúa simultáneamente como servidor de archivos estáticos en `/` y como *reverse proxy* para `/pedidos`, `/sugerir`, `/plan` y `/flota`.
* **Hipótesis:** Son dos interfaces distintas (o al menos dos artefactos de frontend separados). No existe evidencia en el contexto ni en `nginx.conf` de que el build de Flutter Web se copie dentro de `gateway/html` ni de que compartan código fuente.
* **Riesgo:** Confusión durante la presentación o despliegue si se asume que actualizar el repositorio de Flutter actualiza automáticamente lo que se ve al abrir `http://localhost:8080/` en el navegador.
* **Verificación manual (5 min):** Listar el contenido de `gateway/html` en el repositorio del backend para confirmar qué tecnología o páginas estáticas contiene (HTML/JS puro vs. artefactos compilados de Flutter).

---

### 5. Evaluación de seguridad de secretos y reproducibilidad documental
* **Severidad:** Baja
* **Hecho comprobable:**
  * **Secretos:** Ninguno de los fragmentos mostrados contiene contraseñas, tokens, claves de API (por ejemplo, para ORS/OpenRouteService dado que `"ors"` aparece en `OPCIONES["motor"]`, o credenciales de las dos bases PostgreSQL) ni archivos `.env`.
  * **Reproducibilidad:** Se conocen los endpoints principales (`POST /pedidos`, `GET /pedidos/<folio>`, `PATCH /pedidos/<folio>`, `GET /metricas`, `GET /flota`, `POST /sugerir`, `POST /plan`, `POST /recorrido`, `POST /tramo`), el puerto de entrada (`8080:80` en Nginx), la ubicación de los modelos y las notas del README sobre `10.0.2.2:8080` y `modelo_bosque.joblib`.
  * **Lo que falta revisar:** No se incluyen `docker-compose.yml` completo, los `Dockerfile` de cada microservicio, el esquema o migraciones de las dos bases de datos PostgreSQL, la configuración de variables de entorno requeridas para arrancar, ni los comandos exactos de compilación (ej. `flutter build apk` o `flutter build web --dart-define=...`).
* **Hipótesis:** Dado que existen dos bases PostgreSQL y un motor de rutas `"ors"`, es probable que el arranque del backend dependa de variables de entorno no documentadas en estos fragmentos.
* **Riesgo:** Un tercero que intente levantar el entorno o compilar el APK puede quedarse bloqueado por variables de entorno faltantes o por la ausencia de `modelo_bosque.joblib`.
* **Verificación manual (5 min):** Revisar `.gitignore` y el directorio raíz del backend para verificar que no haya archivos `.env` con credenciales reales versionados y comprobar si existe un `.env.example` con las variables necesarias para `docker compose up`.

---

## Las 5 comprobaciones manuales más útiles antes de la demo

1. **Verificar la presencia real de los modelos dentro del contenedor `recomendar`:**
   Confirmar si `modelo_medios.joblib` y `modelo_red.joblib` están cargando correctamente tras `docker compose up --build`, y comprobar qué ocurre al pedir `"modelo": "bosque"` para evitar mostrar un error `503` en vivo.
2. **Probar el flujo completo `POST /pedidos` con datos reales de Flutter:**
   Ejecutar una petición con el JSON exacto que genera `PedidoCreateRequest.toJson()` (incluyendo `fragil: 1`, `destino: {'lat': ..., 'lng': ...}`, sin `distancia_km` ni `volumen_l`) y verificar que `pedidos/validacion.py` lo acepte y devuelva HTTP 200/201.
3. **Validar la conectividad de red en el dispositivo o emulador que se usará en la demo:**
   Confirmar antes de presentar que la URL configurada en `lib/core/api_client.dart` (`localhost:8080`, `10.0.2.2:8080` o la IP local de la laptop) responde desde el entorno cliente elegido, y revisar errores de CORS si se usa Flutter Web.
4. **Confirmar la persistencia y consulta posterior (`GET /pedidos/<folio>` y `GET /flota`):**
   Crear un pedido de prueba y verificar inmediatamente que el folio generado se guarda en PostgreSQL y puede consultarse sin errores de proxy en `gateway/nginx.conf`.
5. **Revisar la limpieza de credenciales y variables de entorno en el entorno de demostración:**
   Verificar que las variables de conexión a las dos bases PostgreSQL y cualquier clave externa (como ORS) estén cargadas en el entorno local sin estar expuestas en el historial de Git.