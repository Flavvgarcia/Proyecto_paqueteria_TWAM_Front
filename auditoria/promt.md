Actúa como segundo revisor de un proyecto universitario de paquetería llamado Llevo. Haz una revisión técnica prudente, no un “examen de hacker”. No reescribas el proyecto y no inventes archivos, rutas ni servicios. Basa tus afirmaciones solamente en el contexto y el código incluidos aquí.

## Contexto del proyecto

- El backend usa Flask y Docker Compose. Nginx recibe tráfico externo en el puerto 8080.
- Hay servicios para pedidos, recomendaciones, rutas, clima y flota, además de dos bases PostgreSQL.
- Flutter está en un repositorio separado del backend.
- Nginx sirve páginas web desde `gateway/html`; Flutter es otra aplicación. No asumas que ambas interfaces son la misma.
- Flutter configura `http://localhost:8080` como URL base. Su README advierte que en un emulador Android puede requerirse `http://10.0.2.2:8080` y que un dispositivo físico necesita una dirección alcanzable.
- El README del backend indica que `modelo_medios.joblib` y `modelo_red.joblib` están en el repositorio, pero que `modelo_bosque.joblib` (aprox. 51 MB) no está incluido. Verifica qué puede concluirse de este dato, sin asumir que todos los modelos estarán disponibles dentro de Docker.
- Los endpoints documentados incluyen `POST /pedidos`, `GET /pedidos/<folio>`, `PATCH /pedidos/<folio>`, `GET /metricas`, `GET /flota`, `POST /sugerir`, `POST /plan`, `POST /recorrido` y `POST /tramo`.

## Fragmento Flutter: JSON que envía al crear un pedido

Archivo: `lib/data/pedidos/models/pedido_create_request.dart`

```dart
Map<String, dynamic> toJson() => {
  'peso_kg': pesoKg,
  'largo_cm': largoCm,
  'ancho_cm': anchoCm,
  'alto_cm': altoCm,
  'valor_declarado_mxn': valorDeclaradoMxn,
  'hora_salida': horaSalida,
  'fragil': fragil ? 1 : 0,
  'refrigerado': refrigerado ? 1 : 0,
  'prioridad': prioridad,
  'zona_destino': zonaDestino,
  'trafico': trafico,
  'destino': {'lat': destinoLat, 'lng': destinoLng},
  'clima': clima,
  'motor': motor,
  'modelo': modelo,
};
```

El repositorio Flutter manda ese JSON a `POST /pedidos` y agrega el encabezado `Idempotency-Key`.

## Fragmento backend: validación del pedido

Archivo: `pedidos/validacion.py`

```python
NUMEROS = {
    "peso_kg": (0, 1000, False),
    "largo_cm": (0, 500, False),
    "ancho_cm": (0, 500, False),
    "alto_cm": (0, 500, False),
    "volumen_l": (0, 3000, False),
    "valor_declarado_mxn": (0, 10_000_000, True),
    "distancia_km": (0, 1000, False),
}
ENTEROS = {"hora_salida": (0, 23)}
CASILLAS = ["fragil", "refrigerado"]
OPCIONES = {
    "prioridad": ["normal", "express", "mismo_dia"],
    "zona_destino": ["centro", "residencial", "periferia", "rural"],
    "clima": ["auto", "despejado", "lluvia", "viento_fuerte"],
    "trafico": ["bajo", "medio", "alto"],
    "modelo": ["arbol", "bosque", "red"],
    "motor": ["ors", "dijkstra"],
}
OPCIONALES = {"distancia_km", "volumen_l", "modelo", "destino", "clima", "motor"}

# La función validar(paquete) devuelve (paquete_limpio, errores).
# Comprueba los campos, convierte números, valida las coordenadas del destino,
# calcula volumen si falta y exige distancia si no se manda destino.
```

Archivo: `pedidos/app.py`, fragmento de `POST /pedidos`

```python
@app.post("/pedidos")
def crear():
    cuerpo = request.get_json(silent=True)
    if not isinstance(cuerpo, dict):
        return jsonify({"servicio": "pedidos", "error": "el cuerpo debe ser JSON"}), 400

    recorrido = ["gateway recibió la petición", "pedidos recibió el paquete"]
    paquete, errores = validar(cuerpo)
    if errores:
        recorrido.append(f"pedidos rechazó el paquete: {len(errores)} campo(s) con error")
        return jsonify({
            "servicio": "pedidos",
            "error": "hay datos inválidos",
            "errores": errores,
            "recorrido": recorrido
        }), 400

    # Después coordina clima, rutas, recomendar, flota y PostgreSQL.
    # Si se guarda correctamente, crea una respuesta con los datos del pedido
    # y el recorrido de los pasos realizados.
    respuesta = {
        **con_siguientes(guardado),
        "servicio": "pedidos",
        "recorrido": recorrido
    }
    return jsonify(respuesta), codigo
```

## Fragmento backend: carga y uso de los modelos

Archivo: `recomendar/app.py`

```python
CARPETA_MODELOS = Path(__file__).resolve().parent / "modelo"

MODELOS = {
    "arbol": ("modelo_medios.joblib", "árbol de decisión"),
    "bosque": ("modelo_bosque.joblib", "random forest"),
    "red": ("modelo_red.joblib", "red neuronal"),
}

@lru_cache(maxsize=3)
def cargar_modelo(key):
    archivo, _ = MODELOS[key]
    ruta = CARPETA_MODELOS / archivo
    if not ruta.exists():
        raise FileNotFoundError(
            f"No esta el archivo {archivo} en recomendar/modelo/"
        )
    return joblib.load(ruta)

@app.post("/sugerir")
def sugerir():
    paquete = request.get_json(silent=True)
    if not isinstance(paquete, dict):
        return jsonify({"servicio": "recomendar", "error": "El cuerpo debe ser JSON"}), 400

    model = paquete.pop("modelo", "arbol") or "arbol"
    if model not in MODELOS:
        return jsonify({
            "servicio": "recomendar",
            "error": f"Modelo desconocido {model}",
            "modelos": list(MODELOS)
        }), 400

    faltantes = [c for c in CAMPOS if c not in paquete]
    if faltantes:
        return jsonify({
            "servicio": "recomendar",
            "error": "Faltan campos",
            "campos": faltantes
        }), 400

    try:
        modelo = cargar_modelo(model)
    except FileNotFoundError as e:
        return jsonify({
            "servicio": "recomendar",
            "error": str(e),
            "modelo": model
        }), 503

    # La respuesta incluye el medio recomendado, alternativas y ranking.
```

## Fragmento Flutter: URL base

Archivo: `lib/core/api_client.dart`

```dart
static final Dio dio = Dio(
  BaseOptions(
    baseUrl: 'http://localhost:8080',
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
    headers: {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    },
  ),
);
```

## Fragmentos de infraestructura

En `docker-compose.yml`, `recomendar` se construye desde `./recomendar` y no tiene una asignación `ports` en el fragmento. Nginx es el servicio que publica `8080:80` y sirve archivos desde `./gateway/html`.

En `gateway/nginx.conf`:

```nginx
location / {
    root /usr/share/nginx/html;
    index index.html;
}

location /pedidos {
    proxy_pass http://$pedidos;
}

location = /sugerir {
    proxy_pass http://$recomendar/sugerir;
}

location = /plan {
    proxy_pass http://$rutas/plan;
}

location = /flota {
    limit_except GET { deny all; }
    proxy_pass http://$flota/vehiculos;
}
```

## Lo que necesito de tu revisión

1. Compara el JSON que genera Flutter con los campos que valida Flask. Señala coincidencias, diferencias y campos que no puedas verificar con estos fragmentos.
2. Evalúa qué evidencia hay sobre la ubicación y disponibilidad de los modelos `.joblib`. Distingue entre “el código intenta cargarlos desde esta ruta” y “el archivo está efectivamente dentro de la imagen Docker”.
3. Revisa el riesgo de que `localhost` no funcione en todas las plataformas y señala qué habría que comprobar para web, emulador y dispositivo físico.
4. Analiza si la evidencia demuestra que Flutter Web y las páginas de Nginx comparten frontend o si son dos interfaces distintas.
5. Indica si el contexto basta para evaluar seguridad de secretos. No afirmes que hay secretos expuestos: explica qué comprobaría el equipo localmente.
6. Comenta si la documentación descrita permite reproducir la ejecución y los builds web/APK; distingue lo que está probado de lo que falta revisar.

Entrega:
- Hallazgos numerados con severidad alta/media/baja.
- En cada hallazgo: evidencia exacta de este contexto, riesgo si aplica y cómo verificarlo manualmente en cinco minutos.
- Separa “hecho comprobable” de “hipótesis”.
- No inventes rutas o archivos. Solo puedes citar los que aparecen en este mensaje.
- Termina con las cinco comprobaciones manuales más útiles antes de la demo.
- No reescribas el proyecto ni propongas cambios de código sin explicar primero el hallazgo.