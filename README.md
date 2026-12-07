# Mi Ciudad Limpia

Aplicación para Android y web que reúne en un mapa la información de **basureros, rutas del carro recolector y puntos de reciclaje de La Paz (Bolivia)**, a partir de los datos abiertos del Gobierno Autónomo Municipal de La Paz (GAMLP).

- Web: https://mi-ciudad-limpia.web.app
- Proyecto académico, UNIFRANZ, Programación de dispositivos móviles (2026).

## Qué resuelve

La pregunta principal es **"¿dónde tiro esto ahora?"**. Al abrir la app, el mapa muestra los 3041 contenedores municipales de basura común y las rutas del carro que pasan a menos de 200 m. La hoja inferior empieza por el basurero más cercano. El reciclaje es un complemento: 125 puntos municipales (Punto Verde, islas verdes, contenedores diferenciados) más los que registran los usuarios después de que un administrador los aprueba.

| Función | Detalle |
|---|---|
| Mapa | Capas de basureros (agrupados por cercanía), rutas cercanas y reciclaje. Búsqueda de zonas de La Paz, "Buscar en esta zona" y ubicación del usuario. |
| Basurero | Capacidad, zona, distancia, "Cómo llegar", rutas que pasan cerca y "Reportar lleno o dañado". |
| Recolección | Rutas que pasan cerca de un lugar (toque en el mapa) y las 19 rutas por zona, cada una con su color. Solo se muestra el turno: la Alcaldía no publica horas. |
| Reciclaje | Puntos cercanos filtrados por material y la guía "Qué reciclar", con un buscador de 34 objetos cotidianos. |
| Cuenta | Inicio de sesión con correo o Google, registro de puntos (quedan pendientes de revisión), "Mis puntos" y eliminación de cuenta con todos sus datos. |
| Administración | Aprobar o rechazar puntos, resolver reportes y cargar los puntos municipales a la base. |
| Ajustes | Tema claro, oscuro o del sistema; color de acento; tamaño de texto; alto contraste; reducir animaciones; radio de búsqueda; formato de hora. Se sincronizan con la cuenta. |

## Arquitectura

```
lib/
  core/        lógica sin dependencias de Flutter: distancias, horarios, residuos, tema
  data/        modelos, consultas (cercanos, búsqueda, rutas), acceso a Firestore
  estado/      estado de la app con provider: mapa, sesión, ajustes
  servicios/   avisos (FCM), avisos de "mis puntos", sincronización de ajustes
  features/    pantallas por función: mapa, basurero, rutas, reciclaje, guía, cuenta, admin...
tool/          descarga y transformación de los datos del GAMLP
assets/data/   datos municipales incluidos en la app (contenedores, rutas, zonas, puntos)
test/          pruebas de lógica, estado, pantallas y accesibilidad
pruebas_reglas/  pruebas de las reglas de Firestore contra el emulador
```

**Decisiones principales**

- **Datos municipales dentro de la app** (`assets/data/`): los contenedores y las geometrías de las rutas no van a Firestore. No gastan lecturas del plan gratuito, funcionan sin conexión, y Firestore no admite arreglos anidados para las líneas de las rutas. Se actualizan con `dart run tool/descargar_datos_gamlp.dart`.
- **Firestore solo para lo editable**: puntos de reciclaje (con revisión), reportes y perfiles. La caché local permite usar el mapa sin señal y funciona con varias pestañas abiertas.
- **Plan gratuito de Firebase (Spark), sin Cloud Functions**: el rol de administrador se asigna a mano en la consola, y las reglas de seguridad hacen cumplir todos los permisos. Los avisos de "tu punto fue aprobado" se calculan en el dispositivo.
- **Mapa con OpenStreetMap** (`flutter_map`) con filtros de color propios para los temas claro y oscuro.
- Estado con `provider`, navegación con `go_router` (direcciones limpias en la web), íconos Phosphor y tipografía Public Sans incluidos en la app.

Las decisiones y sus razones, fase por fase, están en [docs/progreso.md](docs/progreso.md). Los diseños y planes de las últimas fases están en [docs/superpowers/](docs/superpowers/).

## Seguridad (Firestore)

Las reglas viven en [firestore.rules](firestore.rules):

- Cualquiera, sin sesión, ve los puntos **aprobados**. Los pendientes solo los ven su autor y el administrador.
- Un usuario crea puntos **solo como pendientes y a su nombre**. No puede aprobarse, no puede firmar como revisor ni ponerse un motivo de rechazo. Al editar, el punto vuelve a revisión.
- Nadie puede darse el rol de administrador ni cambiar su rol.
- **Forma de los datos**: cada colección acepta solo los campos que escribe la app, con límites de largo, materiales de una lista cerrada, horarios acotados y fechas que deben ser la hora del servidor.
- Los reportes solo los leen su autor y el administrador; solo el administrador los resuelve.

## Pruebas

```bash
flutter analyze                        # sin problemas
flutter test                           # 121 pruebas
npm --prefix pruebas_reglas install    # una vez
firebase emulators:exec --only firestore "npm --prefix pruebas_reglas test"   # 34 pruebas de reglas
```

- **Lógica**: distancias Haversine y distancia punto-polilínea, horarios ("abierto, cierra a las…"), filtros, cercanos, búsqueda, rutas por zona y transformación de los datos del GAMLP.
- **Estado**: capas del mapa, lugar elegido, ajustes y su sincronización.
- **Pantallas**: detalle de basurero, hoja "Aquí cerca", pestaña Reciclaje y navegación (enlace directo sin historial, página no encontrada, textos en español).
- **Accesibilidad**: pautas de Flutter en claro y oscuro: objetos tocables de al menos 48 px, etiquetas para lector de pantalla y contraste WCAG AA.
- **Reglas**: lo que la app escribe pasa; lo indebido se rechaza (permisos y forma de los datos).

El emulador de Firestore requiere Java 21.

## Cómo ejecutar

Requisitos: Flutter 3.47 o superior, y Firebase CLI para desplegar.

```bash
flutter pub get
flutter run -d chrome          # web
flutter run                    # Android
flutter build web --release
firebase deploy --only hosting,firestore:rules
```

La firma de la versión de Android usa `android/key.properties` y una clave fuera del repositorio.

## Limitaciones conocidas

- **Horarios del carro**: los datos del GAMLP solo traen el turno (mañana, tarde, noche). No se muestran horas porque no hay una fuente oficial vigente.
- **Materiales de islas verdes y contenedores diferenciados**: la capa municipal no los incluye. Se usan los habituales, marcados como no verificados (la app avisa que hay que revisar la etiqueta), y el administrador los puede corregir.
- **Mapa base**: usa los servidores gratuitos de OpenStreetMap, sujetos a su política de uso.
- **Sin límite de frecuencia** para reportes y registros: requeriría Cloud Functions (plan pago). Las reglas limitan quién escribe y qué escribe.

## Créditos

- Datos: Gobierno Autónomo Municipal de La Paz, Sistema de Información Territorial (SIT).
- Mapa: © colaboradores de OpenStreetMap.
- Íconos: Phosphor Icons (MIT). Tipografía: Public Sans (OFL).
