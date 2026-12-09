# Segunda revisión técnica del proyecto Llevo

**Enfoque:** revisión de integración, despliegue, configuración y
reproducibilidad. No es una auditoría de penetración ni una evaluación
exhaustiva de seguridad.

**Alcance:** únicamente se consideran los fragmentos de código, rutas y
contexto proporcionados. No se ha inspeccionado el repositorio completo
ni se ha ejecutado Docker, Flask o Flutter.

## Resumen ejecutivo

La arquitectura descrita tiene una separación razonable entre gateway,
servicios backend, bases de datos y aplicación Flutter. Sin embargo, hay
varios puntos de integración que deben comprobarse antes de considerar
reproducible la demostración.

  Área revisada                            Resultado
  ---------------------------------------- ---------------------------
  JSON Flutter y validación Flask          Parcialmente verificable
  Disponibilidad de modelos ML             Riesgo por verificar
  URL base de Flutter                      Dependiente de plataforma
  Interfaces web                           Separación identificable
  Secretos y credenciales                  Sin evidencia suficiente
  Reproducibilidad de ejecución y builds   Sin evidencia suficiente

------------------------------------------------------------------------

## 1. Integración entre el JSON de Flutter y la validación de Flask

**Severidad: media**

### Hecho comprobable

Flutter envía los siguientes campos al crear un pedido:

``` dart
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

Flask define los siguientes campos numéricos:

-   `peso_kg`
-   `largo_cm`
-   `ancho_cm`
-   `alto_cm`
-   `volumen_l`
-   `valor_declarado_mxn`
-   `distancia_km`

También define:

-   `hora_salida` como entero entre 0 y 23.
-   `fragil` y `refrigerado` como casillas.
-   Las opciones permitidas para prioridad, zona, clima, tráfico, modelo
    y motor.

### Comparación de campos

  -----------------------------------------------------------------------
  Campo Flutter           Validación Flask        Evaluación
  ----------------------- ----------------------- -----------------------
  `peso_kg`               Numérico                Coincide

  `largo_cm`              Numérico                Coincide

  `ancho_cm`              Numérico                Coincide

  `alto_cm`               Numérico                Coincide

  `valor_declarado_mxn`   Numérico                Coincide

  `hora_salida`           Entero 0-23             Coincide si se envía un
                                                  valor válido

  `fragil`                Casilla                 Coincide aparentemente

  `refrigerado`           Casilla                 Coincide aparentemente

  `prioridad`             Opciones definidas      Coincide si utiliza una
                                                  opción permitida

  `zona_destino`          Opciones definidas      Coincide si utiliza una
                                                  opción permitida

  `trafico`               Opciones definidas      Coincide si utiliza una
                                                  opción permitida

  `destino`               Coordenadas             Coincide
                                                  conceptualmente

  `clima`                 Opciones definidas      Coincide si utiliza una
                                                  opción permitida

  `motor`                 Opciones definidas      Coincide si utiliza una
                                                  opción permitida

  `modelo`                Opciones definidas      Coincide si utiliza una
                                                  opción permitida
  -----------------------------------------------------------------------

### Diferencias y aspectos no verificables

**1. `volumen_l`**

El backend lo contempla como opcional y señala que calcula el volumen
cuando falta. Flutter no lo envía en el fragmento proporcionado.

Esto no representa necesariamente un error: el backend parece contemplar
expresamente ese escenario.

**2. `distancia_km`**

Flask lo contempla como opcional, pero exige distancia cuando no se
proporciona `destino`. Flutter proporciona `destino`, por lo que, en
principio, no necesitaría enviar la distancia.

**3. `destino`**

Flutter envía:

``` json
{
  "destino": {
    "lat": 0,
    "lng": 0
  }
}
```

La validación indica que comprueba las coordenadas, pero no se
proporciona su implementación.

No es posible confirmar:

-   Los límites geográficos aceptados.
-   Si exige ambos valores.
-   Si acepta valores nulos.
-   Si comprueba que las coordenadas sean numéricas.

**4. Valores booleanos**

Flutter transforma los booleanos en `1` y `0`. El backend declara que
`fragil` y `refrigerado` son casillas, pero no tenemos el código que
confirma si acepta exactamente esos valores.

**5. Campos requeridos**

No se proporciona el contenido completo de `validar(paquete)`. Por
tanto, no podemos afirmar que todos los campos enviados por Flutter sean
obligatorios o que la validación acepte exactamente esa estructura.

### Riesgo

Una diferencia entre los valores generados por Flutter y los admitidos
por Flask puede provocar respuestas HTTP 400 durante la creación de
pedidos.

### Verificación manual en cinco minutos

1.  Abrir Flutter y crear un pedido de prueba.
2.  Revisar el JSON enviado en las herramientas de depuración de la
    petición.
3.  Comparar sus campos con `pedidos/validacion.py`.
4.  Probar el envío con `fragil: 1` y `refrigerado: 0`.
5.  Comprobar que `POST /pedidos` devuelve una respuesta exitosa y que
    el pedido se guarda.

**Conclusión:** la estructura del JSON presenta una correspondencia
bastante buena con la validación documentada. No hay evidencia
suficiente para afirmar que existe un error de integración.

------------------------------------------------------------------------

## 2. Disponibilidad de los modelos `.joblib` dentro de Docker

**Severidad: alta**

Este es uno de los puntos más importantes para revisar antes de la
demostración.

### Hecho comprobable

El código de `recomendar/app.py` define:

``` python
CARPETA_MODELOS = Path(__file__).resolve().parent / "modelo"

MODELOS = {
    "arbol": ("modelo_medios.joblib", "árbol de decisión"),
    "bosque": ("modelo_bosque.joblib", "random forest"),
    "red": ("modelo_red.joblib", "red neuronal"),
}
```

La carga se realiza construyendo la ruta a partir de `CARPETA_MODELOS` y
el nombre del archivo. Antes de cargarlo, se comprueba su existencia:

``` python
if not ruta.exists():
    raise FileNotFoundError(
        f"No esta el archivo {archivo} en recomendar/modelo/"
    )
return joblib.load(ruta)
```

Además, el README del backend indica:

-   `modelo_medios.joblib` está en el repositorio.
-   `modelo_red.joblib` está en el repositorio.
-   `modelo_bosque.joblib`, de aproximadamente 51 MB, no está incluido.

### Qué podemos concluir

  Modelo                   Evidencia disponible
  ------------------------ ---------------------------------------------
  `modelo_medios.joblib`   El README indica que está en el repositorio
  `modelo_red.joblib`      El README indica que está en el repositorio
  `modelo_bosque.joblib`   El README indica que no está incluido

La presencia en el repositorio no demuestra que los archivos estén
dentro de la imagen Docker.

Hay que distinguir tres situaciones:

1.  **Archivo en el repositorio:** el README afirma que dos modelos
    están incluidos.
2.  **Archivo disponible durante la ejecución:** depende de cómo se
    construya la imagen.
3.  **Archivo cargable por el servicio:** depende de que exista en la
    ruta que utiliza `cargar_modelo()` y de que `joblib.load()` pueda
    procesarlo.

No tenemos evidencia del contenido del Dockerfile de `recomendar`, de
las instrucciones de copia ni de los volúmenes configurados.

Por tanto, no podemos confirmar que los dos modelos incluidos en el
repositorio estén dentro de Docker.

Tampoco podemos asegurar que el modelo de bosque sea completamente
inaccesible: podría existir algún mecanismo externo de incorporación,
pero no está documentado en el contexto.

### Riesgo

Si se selecciona `bosque` y el archivo no está disponible, el servicio
captura `FileNotFoundError` y devuelve HTTP 503.

Esto significa que la recomendación puede funcionar con `arbol` y `red`,
pero fallar al seleccionar `bosque`.

Hay otra cuestión importante: la existencia del archivo no garantiza que
pueda cargarse correctamente. También puede haber incompatibilidades
entre las versiones de las dependencias utilizadas para serializar y
cargar el modelo.

### Verificación manual en cinco minutos

1.  Revisar el Dockerfile del servicio `recomendar`.
2.  Comprobar si los archivos `.joblib` se incorporan a la imagen.
3.  Ejecutar:

``` powershell
docker compose exec recomendar ls -lh
```

4.  Comprobar la disponibilidad de los archivos en la carpeta `modelo`.
5.  Probar `POST /sugerir` seleccionando individualmente `arbol`, `red`
    y `bosque`.

**Conclusión:** existe evidencia de una posible limitación funcional del
modelo de bosque. La disponibilidad efectiva de los otros dos modelos
dentro de Docker sigue sin demostrarse.

------------------------------------------------------------------------

## 3. Configuración de `localhost` en Flutter

**Severidad: media**

### Hecho comprobable

En `lib/core/api_client.dart`:

``` dart
static final Dio dio = Dio(
  BaseOptions(
    baseUrl: 'http://localhost:8080',
  ),
);
```

La infraestructura indica que Nginx publica `8080:80`.

Además, el README de Flutter advierte que:

-   En emuladores Android puede requerirse `http://10.0.2.2:8080`.
-   En dispositivos físicos se necesita una dirección alcanzable.

### Análisis por plataforma

**Flutter Web**

`localhost` hace referencia al equipo donde se ejecuta el navegador.

Si el navegador y Docker se ejecutan en el mismo equipo, la dirección
puede funcionar. Si se accede desde otro equipo, `localhost` apuntará a
ese otro equipo.

**Emulador Android**

`localhost` apunta al propio emulador, no necesariamente al equipo que
ejecuta Docker. El README identifica `10.0.2.2` como alternativa para
acceder al equipo anfitrión.

**Dispositivo físico**

Se requiere una dirección IP o nombre de host accesible desde el
dispositivo. También deben comprobarse la red, el firewall y la
publicación del puerto.

### Riesgo

La configuración actual puede hacer que la aplicación funcione en un
entorno y falle en otro sin que exista un problema en Flask o en los
servicios backend.

También hay un aspecto adicional para Flutter Web: si se utiliza un
origen diferente al del backend, hay que comprobar que Nginx y los
servicios permitan correctamente las peticiones del navegador,
incluyendo CORS cuando corresponda.

No tenemos evidencia suficiente para afirmar que exista un problema de
CORS.

### Verificación manual en cinco minutos

  -----------------------------------------------------------------------
  Entorno                             Comprobación
  ----------------------------------- -----------------------------------
  Navegador local                     Abrir `http://localhost:8080`

  Emulador Android                    Probar `http://10.0.2.2:8080`

  Dispositivo físico                  Probar la IP local del equipo que
                                      ejecuta Docker

  Todos                               Comprobar que responde `GET /flota`
                                      o una ruta disponible
  -----------------------------------------------------------------------

**Conclusión:** la configuración es válida bajo determinadas
condiciones, pero no es universal. La advertencia del README es
pertinente y debería comprobarse durante la demo.

------------------------------------------------------------------------

## 4. Relación entre Flutter Web y las páginas servidas por Nginx

**Severidad: baja**

### Hecho comprobable

El contexto establece expresamente que:

-   Nginx sirve páginas web desde `gateway/html`.
-   Flutter está en un repositorio separado.
-   Flutter utiliza Dio para comunicarse con el backend.
-   Nginx publica el puerto 8080.
-   La configuración de Nginx contiene:

``` nginx
location / {
    root /usr/share/nginx/html;
    index index.html;
}
```

Esto indica que Nginx tiene una configuración para servir contenido web
estático.

### ¿Son la misma interfaz?

No existe evidencia suficiente para afirmar que Flutter Web sea el
contenido que Nginx sirve desde `gateway/html`.

Tampoco podemos afirmar que sean completamente independientes en
términos funcionales, porque ambas podrían comunicarse con los mismos
servicios backend.

La distinción importante es:

  Elemento         Función comprobable
  ---------------- -------------------------------------
  `gateway/html`   Contenido web servido por Nginx
  Flutter          Aplicación cliente independiente
  Dio              Cliente HTTP utilizado por Flutter
  Nginx            Gateway y servidor de contenido web

La arquitectura descrita permite que existan dos interfaces:

1.  Una interfaz web estática servida directamente por Nginx.
2.  Una aplicación Flutter que consume los endpoints del backend.

Sin embargo, no conocemos el contenido real de `gateway/html`, por lo
que no podemos determinar qué funcionalidades tiene esa interfaz.

### Riesgo

El riesgo principal es documental y de demostración: presentar ambas
interfaces como si fueran la misma aplicación podría generar confusión
sobre qué frontend se está ejecutando y cuál consume los servicios.

### Verificación manual en cinco minutos

1.  Abrir `gateway/html` y revisar su contenido.
2.  Identificar el archivo `index.html` que sirve Nginx.
3.  Ejecutar Flutter Web por separado.
4.  Comparar ambas interfaces visualmente.
5.  Comprobar si las dos realizan peticiones a los mismos endpoints.

**Conclusión:** hay evidencia de dos componentes de presentación
diferenciados, pero no de que compartan el mismo frontend.

------------------------------------------------------------------------

## 5. Evaluación de secretos y credenciales

**Severidad: media**

### Hecho comprobable

El contexto incluye:

-   Dos bases de datos PostgreSQL.
-   Docker Compose.
-   Un gateway Nginx.
-   Varios servicios backend.
-   Una aplicación Flutter independiente.

No se proporcionan archivos de configuración completos, variables de
entorno, credenciales ni mecanismos de gestión de secretos.

### ¿Es posible determinar si existen secretos expuestos?

No.

No sería técnicamente correcto afirmar que hay contraseñas, tokens o
credenciales expuestas sin haber inspeccionado el código y la
configuración correspondientes.

Tampoco es posible afirmar que estén correctamente protegidos.

### Qué debería comprobar el equipo

  -----------------------------------------------------------------------
  Elemento                            Qué revisar
  ----------------------------------- -----------------------------------
  Docker Compose                      Credenciales escritas directamente
                                      en la configuración

  Configuración Flask                 Claves secretas y credenciales de
                                      servicios

  PostgreSQL                          Usuarios, contraseñas y cadenas de
                                      conexión

  Flutter                             URLs y posibles claves incorporadas
                                      al cliente

  Git                                 Historial de commits con
                                      información sensible

  Imágenes Docker                     Variables o archivos sensibles
                                      incorporados durante la
                                      construcción
  -----------------------------------------------------------------------

Un punto importante: cualquier secreto incluido en una aplicación
Flutter distribuida puede extraerse del paquete. Por eso, las
credenciales privadas de PostgreSQL o de otros servicios internos no
deberían depender de mantenerse ocultas dentro del cliente.

### Verificación manual en cinco minutos

Desde PowerShell, dentro del repositorio:

``` powershell
git grep -n -i -E "password|secret|token|api_key|database_url"
```

Después:

1.  Revisar el resultado manualmente.
2.  Distinguir entre variables de ejemplo y credenciales reales.
3.  Revisar las variables utilizadas por Docker Compose.
4.  Comprobar que los secretos no estén incluidos en el repositorio ni
    en el cliente Flutter.
5.  Revisar el historial si existen indicios de credenciales
    anteriormente versionadas.

**Conclusión:** el contexto no permite evaluar el estado real de la
seguridad de secretos. Se necesita una inspección local de configuración
y repositorios.

------------------------------------------------------------------------

## 6. Reproducibilidad de la ejecución y los builds

**Severidad: media**

### Hecho comprobable

La información proporcionada permite identificar:

-   Un backend basado en Flask.
-   Docker Compose como mecanismo de orquestación.
-   Nginx como gateway.
-   Servicios separados para pedidos, recomendaciones, rutas, clima y
    flota.
-   Dos bases de datos PostgreSQL.
-   Flutter como cliente en otro repositorio.
-   Una configuración de URL base en Flutter.
-   Una colección de endpoints documentados.

También conocemos que los modelos `modelo_medios.joblib` y
`modelo_red.joblib` aparecen en el repositorio según su README, mientras
que `modelo_bosque.joblib` no está incluido.

### ¿Es suficiente para reproducir el proyecto?

No completamente.

Hay que distinguir entre que una arquitectura esté documentada y que su
ejecución sea reproducible desde cero.

  -----------------------------------------------------------------------
  Aspecto                 Evidencia disponible    Qué falta comprobar
  ----------------------- ----------------------- -----------------------
  Backend Flask           Está identificado       Dependencias y
                                                  versiones

  Docker Compose          Está identificado       Configuración completa
                                                  y variables

  Nginx                   Se muestran rutas de    Configuración completa
                          configuración           y resolución de
                                                  servicios

  PostgreSQL              Se indica que existen   Inicialización y datos
                          dos bases               necesarios

  Modelos ML              Se identifican los      Incorporación efectiva
                          archivos                a las imágenes

  Flutter                 Se identifica el        Dependencias y
                          cliente y su URL        configuración de
                                                  compilación

  Flutter Web             Se identifica Flutter   Build y publicación de
                          separado                sus archivos

  APK                     Se identifica Flutter   Configuración Android y
                                                  compilación
  -----------------------------------------------------------------------

### Observaciones técnicas

**A. Ejecución del backend**

Conocer que se utiliza Docker Compose no demuestra que el proyecto pueda
levantarse desde una instalación limpia.

Para confirmarlo se necesita comprobar que las imágenes se construyen,
los contenedores arrancan y los servicios se comunican.

**B. Resolución de endpoints**

La configuración de Nginx muestra algunas rutas explícitas:

``` nginx
location /pedidos {
    proxy_pass http://$pedidos;
}

location = /sugerir {
    proxy_pass http://$recomendar/sugerir;
}
```

Sin embargo, no se proporciona la configuración completa.

Por ello, no se puede afirmar que todos los endpoints documentados
tengan una ruta pública correctamente configurada.

**C. Flutter Web**

El hecho de tener una aplicación Flutter no demuestra que exista un
build web funcional ni que sus archivos estén publicados en Nginx.

Además, no debe confundirse la compilación web de Flutter con las
páginas que Nginx sirve desde `gateway/html`.

**D. APK**

No se proporcionan resultados de compilación Android ni evidencia de que
el APK se haya generado correctamente.

Tampoco se conocen las versiones de Flutter, Gradle o las dependencias
utilizadas.

### Verificación manual en cinco minutos

Para el backend:

``` powershell
docker compose config
docker compose up -d --build
docker compose ps
```

Para Flutter, desde el repositorio correspondiente:

``` powershell
flutter doctor
flutter pub get
flutter build web
flutter build apk
```

La ejecución de estos comandos sirve como comprobación inicial, pero no
demuestra por sí sola que las aplicaciones funcionen correctamente.

También hay que probar la comunicación real entre Flutter, Nginx y el
backend.

**Conclusión:** existe documentación suficiente para entender la
arquitectura general, pero no para garantizar una reproducción completa
de los builds web/APK y de la infraestructura.

------------------------------------------------------------------------

# Las cinco comprobaciones manuales más útiles antes de la demo

Estas serían las prioridades como segundo revisor, ordenadas por su
impacto potencial sobre el funcionamiento del sistema.

1.  **Comprobar los tres modelos de recomendación.** Verificar que
    `arbol` y `red` cargan correctamente y determinar si `bosque`
    devuelve HTTP 503.
2.  **Crear un pedido desde Flutter.** Comprobar que el JSON pasa la
    validación Flask y que el pedido queda guardado en PostgreSQL.
3.  **Probar la conexión según la plataforma.** Verificar `localhost` en
    navegador, `10.0.2.2` en emulador Android y una dirección alcanzable
    en dispositivo físico.
4.  **Levantar la infraestructura desde cero.** Ejecutar
    `docker compose config` y `docker compose up -d --build`; comprobar
    que todos los servicios necesarios arrancan.
5.  **Comprobar los builds y las interfaces.** Generar Flutter Web y
    APK, distinguirlos de `gateway/html` y comprobar que las interfaces
    acceden a los endpoints esperados.

## Dictamen final del segundo revisor

El proyecto Llevo presenta una arquitectura distribuida identificable y
una integración Flutter-Flask que, según los fragmentos proporcionados,
tiene correspondencia razonable en la estructura de datos.

No obstante, hay tres cuestiones que merecen atención especial:

1.  **Disponibilidad de los modelos:** no está demostrada su
    incorporación efectiva a Docker y existe una limitación documentada
    para el modelo de bosque.
2.  **Conectividad de Flutter:** `localhost` no es una dirección
    universal para todos los entornos de ejecución.
3.  **Reproducibilidad:** la documentación descrita no demuestra que
    otra persona pueda levantar toda la infraestructura y generar ambos
    builds sin problemas.

Por otra parte, no hay evidencia suficiente para señalar una
vulnerabilidad concreta en el manejo de secretos ni para afirmar que
Flutter Web y las páginas de Nginx sean una misma interfaz.

**Mi valoración:** el proyecto tiene una arquitectura técnicamente
coherente sobre el papel, pero necesita pruebas de ejecución e
integración para respaldar que está listo para una demostración
funcional. No recomendaría declarar fallos definitivos en los puntos
pendientes sin realizar primero las verificaciones indicadas.
