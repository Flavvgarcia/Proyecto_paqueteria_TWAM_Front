# Comparación de auditorías con IA — Proyecto Llevo

## Herramientas utilizadas

Para realizar esta auditoría se utilizaron las siguientes herramientas en la nube:

- **IA A:** ChatGPT (GPT-6) 
- **IA B:** Gemini (Hydrogen 4) 

Se eligieron estos dos modelos porque son de los más utilizados a nivel global y sus planes gratuitos nos permitieron realizar la actividad sin demoras, se incluyeron las respuestas de cada herramienta en `chatgpt.md` y `gemini.md` respectivamente.

## Contexto proporcionado

A ambas IA se les proporcionó el promt `promt.md`, que incluye:

- **Resumen de arquitectura:** backend Flask con Docker Compose, Nginx en el puerto 8080, servicios de pedidos, recomendaciones, rutas, clima y flota, y PostgreSQL.
- **Separación de interfaces:** Flutter está en otro repositorio; Nginx sirve páginas desde `gateway/html`.
- **Endpoints principales:** pedidos, métricas, flota, recomendaciones y rutas.
- **Fragmentos de código:** el JSON que construye Flutter, una parte de la creación del pedido en Flask, la carga de modelos `.joblib`, la URL base de Flutter y fragmentos de `docker-compose.yml` y `nginx.conf`.
- **Preguntas para las IA:** contrato JSON, disponibilidad de modelos, URL por plataforma, CORS, diferencias entre interfaces, secretos y documentación de ejecución y builds.
- **Instrucciones para limitar respuestas inventadas:** usar solo la evidencia proporcionada, separar hechos de hipótesis y no inventar archivos ni rutas.

## Información excluida

También se excluyó información sensible, como variables de entorno, contraseñas, claves API, tokens, datos de usuarios y archivos binarios `.joblib`, para no comprometer la seguridad del sistema.

## Tabla de hallazgos

Con base en los resultados obtenidos, comparamos los problemas detectados por ambas IA. Además, se corroboró que dichos problemas realmente existieran en el código y se dio una propuesta de mejora en caso de ser necesario.

| Hallazgo | IA A (ChatGPT) | IA B (Gemini) | ¿Lo vimos en el código? | Qué haremos |
|---|---|---|---|---|
| JSON de Flutter y backend | ChatGPT dice que coinciden en general, pero recomienda probar. | Gemini deja algunos valores por revisar. | **Sí:** los campos y las reglas revisadas coinciden. Falta probar los valores que manda la app. | Probaremos crear un pedido desde Flutter. Por ahora no cambiaremos el contrato. |
| Uso de `Idempotency-Key` | ChatGPT no lo marca como falla. | Gemini dice que no se puede confirmar con el fragmento. | **Sí:** Flask lee y valida la clave antes de crear el pedido. | Probaremos enviar dos veces la misma solicitud y confirmar que no se duplique. |
| Disponibilidad del modelo `bosque` | ChatGPT dice que falta comprobarlo dentro de Docker. | Gemini advierte que no está en el repositorio y podría fallar. | **Parcial:** el README dice que no está en Git y Flask responde 503 si no encuentra el archivo. Falta revisar la imagen Docker. | Revisaremos el contenedor y probaremos los tres modelos antes de la demo. |
| URL fija `http://localhost:8080` | ChatGPT señala diferencias entre plataformas. | Gemini advierte problemas en Android y otros entornos. | **Parcial:** la URL fija está en Flutter y el README menciona otras direcciones para emulador y dispositivo. Falta probar en el equipo de la demo. | Probaremos la conexión en el dispositivo que vamos a usar y anotaremos la URL correcta. |
| Configuración CORS de Nginx | ChatGPT dice que hay que comprobarla. | Gemini cree que faltan cabeceras. | **No, para el origen local:** Nginx sí permite `localhost` y `127.0.0.1`. Otros orígenes no están permitidos automáticamente. | No haremos cambios por ahora. Si usamos otro host, revisaremos su origen. |
| Flutter y páginas de Nginx | ChatGPT dice que no se demuestra que estén conectados. | Gemini recomienda revisar si son interfaces distintas. | **Sí:** Flutter está en otro repositorio y Nginx sirve las páginas de `gateway/html`. No vimos que el build de Flutter se publique ahí. | Aclararemos cuál interfaz mostraremos y cómo se ejecuta cada una. |
| Posible exposición de secretos | ChatGPT recomienda revisar el repo y su historial. | Gemini dice que no puede saberlo con los fragmentos recibidos. | **Parcial:** el `.env` actual está ignorado y no está versionado; falta revisar el historial. | No compartiremos el `.env`. Revisaremos el historial y cambiaremos credenciales si se publicaron. |
| Instrucciones para ejecutar y compilar | ChatGPT pide probar la reproducción y revisar los builds. | Gemini dice que falta información para confirmarlo. | **Parcial:** el README del backend explica cómo configurarlo y levantarlo. El de Flutter explica cómo ejecutarlo en Chrome, pero no los builds web/APK. | Probaremos el arranque y agregaremos al README los comandos de build que usemos. |

## Falsos positivos

Se detectaron los siguientes falsos positivos; la mayoría se generaron por no poder darles acceso completo a nuestro proyecto a las IA:

- **“Nginx no configura CORS”**: no se confirma. La configuración sí incluye cabeceras CORS para orígenes locales; un origen remoto distinto requiere revisión.
- **“El backend no maneja `Idempotency-Key`”**: no se confirma al leer la función completa. `pedidos/app.py` valida y procesa ese encabezado; la IA solo había recibido un fragmento parcial.
- **“No se puede saber cómo valida coordenadas o casillas”**: la duda se resuelve en `pedidos/validacion.py`, que acepta `0/1` o booleanos para las casillas y valida coordenadas numéricas dentro de rango.
- **“Faltan variables para levantar el backend”**: no se debe concluir solo por no haber recibido el archivo de configuración. El README documenta `.env.example` y las variables de arranque; conviene probarlo desde un entorno limpio.

## Cambios realizados según las recomendaciones de la IA

1. Se cambiarán todas las URL fijas por variables de entorno para evitar que el proyecto se tenga que modificar al momento de pasar a producción.

## Pendiente

Comprobar la conectividad con un dispositivo real, como lo sugiere Gemini, no fue posible, ya que el equipo encargado de la auditoría no cuenta con un dispositivo Android, por lo cual se tuvo que limitar a hacer pruebas desde el emulador de Android Studio.

## Conclusiones

Auditar con herramientas de IA gratuitas es posible; sin embargo, al no poder darles el contexto completo, tienden a inventar las cosas que faltan, por lo cual se debe indicar explícitamente que se enfoquen solo en lo que se conoce. Además, suelen dar explicaciones de más que complican la lectura de los resultados. En caso de que requiriéramos volver a realizar una auditoría de este tipo, buscaríamos optar por algún agente que pudiera tener acceso al proyecto completo y así observar todo el contexto y evitar que tenga alucinaciones por no conocer todo el panorama.

