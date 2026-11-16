# Registro de avance — plan: C:\Users\yurij\.claude\plans\informe-reciclaje-apa6-pdf-tio-necesito-wondrous-valley.md

Rama de trabajo: `desarrollo`. Maqueta aprobada: https://claude.ai/artifact/8ye2rGSijAdbYuPBQZyrHC

## Fase 1 — Proyecto
- Proyecto Flutter (android, web) creado, git iniciado.
- Ruling: el plan no tiene briefs por tarea; se ejecuta por fases con TDD en la lógica — costo si está mal: menos trazabilidad por tarea.

## Fase 2 — Datos GAMLP
- `tool/descargar_datos_gamlp.dart` genera `assets/data/{contenedores,rutas,zonas}.json` y `tool/datos/puntos_gamlp.json`.
- Ruling: JSON compacto propio en vez de GeoJSON — menos peso y parseo directo — costo si está mal: escribir un exportador si se necesita GeoJSON.
- Ruling: se usan dos capas de rutas: `rutas_recoleccion_basura_selec` (19 rutas con nombre/código) y `rutas_recoleccion_basura_lpl` (504 tramos sin nombre, agrupados por servicio+turno) — la selección sola cubre poca ciudad — costo si está mal: rutas superpuestas en el mapa.
- Ruling: materiales de islas verdes (plástico, papel, cartón, vidrio, metal) y contenedores diferenciados (plástico, papel, cartón) son supuestos, marcados `materialesVerificados: false` y editables por admin — la capa no los trae — costo si está mal: información incorrecta hasta que el admin la corrija.
- Ruling: script de descarga en Dart (no Node) para que el proyecto use un solo lenguaje.

## Fase 3 — Interfaz base (sin Firebase)
- Lógica con pruebas: distancias, horario abierto/cerrado, filtros, cercanos, rutas cercanas, búsqueda (41 pruebas).
- Pantallas: mapa (teléfono con hoja inferior, escritorio con barra lateral), detalle, rutas cercanas, ajustes, guía.
- Ruling: `phosphor_flutter` 2.1.0 no compila con Flutter 3.47 (IconData es final); se usan las fuentes TTF de Phosphor con constantes propias en `lib/core/iconos.dart` — costo si está mal: agregar íconos a mano.
- Ruling: CARTO ahora exige clave de API; se usan tiles de OpenStreetMap con filtros de color propios (claro suave y oscuro) — costo si está mal: depender de la política de uso justo de tile.openstreetmap.org.
- Ruling: capas del mapa en hoja inferior modal en vez de menú flotante de la maqueta — más accesible en teléfono — costo si está mal: diferencia visual menor.
- Ruling: los puntos municipales se leen de assets hasta conectar Firestore.
- Nota TDD: en `consultas.dart` prueba e implementación se escribieron juntas (no se vio fallar primero).

## Fase 4 — Firebase
- Proyecto `mi-ciudad-limpia` (Spark). Apps Android (`com.miciudadlimpia.app`, SHA-1/256 de depuración registrados) y web.
- `firestore.rules` con 20 pruebas en el emulador (`pruebas_reglas/`); verificadas contra reglas abiertas (14 fallan). Publicadas.
- Ruling: el emulador exige Java 21; se descargó Temurin 21 portable en %LOCALAPPDATA%\Programs\Temurin — costo si está mal: ~200 MB en disco.
- Ruling: sin índices compuestos; las listas propias y de admin se ordenan en el dispositivo — evita configurar índices — costo si está mal: más lento con miles de puntos.
- App conectada: puntos aprobados en tiempo real desde Firestore (con respaldo de assets mientras la base está vacía o sin conexión), sesión con correo y Google, registro/edición de puntos (quedan pendientes), panel de admin (aprobar/rechazar, reportes, carga de puntos municipales), reportes, avisos FCM por tema `general` en Android.
- Ruling: la carga de puntos municipales se hace desde el panel de admin dentro de la app, no con un script Node + clave de cuenta de servicio — evita manejar una clave privada — costo si está mal: requiere iniciar sesión como admin para cargar.
- Ruling: los avisos push automáticos "tu punto fue aprobado" necesitan Cloud Functions (plan Blaze). En su lugar, aviso dentro de la app al abrirla (compara con el último estado guardado en el dispositivo) — costo si está mal: no llega con la app cerrada.
- Ruling: avisos push en web requieren clave VAPID y no admiten temas desde el cliente; por ahora solo Android.

## Fase 5 — Ajustes tras la primera prueba del usuario
- Navegación fija: barra inferior (teléfono) y barra lateral de íconos (escritorio) con Mapa, Rutas, Qué reciclar y Cuenta. Se quitó el menú desplegable.
- Ruling: se cambió "sin barra inferior que tape el mapa" del plan por una barra inferior fija — el usuario encontró poco intuitivo el menú desplegable — costo si está mal: 68 px menos de mapa en teléfono.
- Filtro de rutas por turno y por servicio (puerta a puerta / vaciado de contenedores) en el menú de capas.
- Rendimiento: marcadores de basureros y líneas de rutas en caché; sin borde en las rutas no resaltadas; sombras de texto más livianas.
- Ruling: envolver toda la capa de baldosas en ColorFiltered no se verificó en web (las capturas sin GPU salían negras); se mantiene el filtro por baldosa, que sí se verificó.
- Corrección: los puntos municipales desaparecían en cuanto Firestore tenía un punto aprobado; ahora se combinan (gana la nube si el id coincide).
- Ruling: un punto municipal no se puede borrar del mapa solo desde Firestore mientras siga en assets — costo si está mal: hay que regenerar assets para quitarlo.
- Corrección: los grupos de basureros desbordaban 0,2 px.
- "Qué reciclar": buscador "¿Dónde va esto?" (34 objetos con sinónimos), 3 pasos, materiales desplegables con enlace al mapa filtrado y 5 videos verificados por oEmbed (La Paz Municipio, GAMLP, RedCicla Bolivia, Green Data, Ecovidrio).
- `tool/generar_iconos.sh` regenera lib/core/iconos.dart.

## Fase 6 — Mapa sin saturación y ajustes sincronizados
- El mapa abre solo con puntos de reciclaje; basureros y rutas apagados por defecto (Ajustes > "al abrir" los enciende).
- Menú de capas por secciones: tipos de punto (punto verde, islas verdes, diferenciados, centros de acopio y otros), basureros, rutas por turno y servicio, "Ocultar todas".
- Pestaña Rutas: "Ver en el mapa" fija rutas una por una.
- Corrección: "BOTTOM OVERFLOWED" en marcadores con etiqueta; ahora la etiqueta va en un Stack y no puede desbordar.
- Ajustes sincronizados en `usuarios/{uid}.preferencias`: al iniciar sesión manda la cuenta; luego cada cambio se sube con 1,5 s de espera.
- Ruling: las claves locales de ajustes pasaron a `ajuste_*`; quien ya tenía ajustes en el navegador los pierde una vez — costo si está mal: volver a elegir tema/color.
- "Rutas por zona": las 19 rutas con nombre, cada una con color propio (paletaRutas), activables una por una o todas; en el menú de capas y en la pestaña Rutas.
- Ruling: 5 nombres vienen cortados en la capa del GAMLP ("LA MER..."); se muestran las zonas completas + "y otras zonas" en vez de adivinar el resto — costo si está mal: el usuario no ve la última zona de esas rutas.
- Ruling: en nombres de lugares El/La/Los van con mayúscula (Villa El Carmen).

## Fase 7 — Publicación
- Web publicada en https://mi-ciudad-limpia.web.app (Firebase Hosting). Reglas con eliminación de cuenta publicadas (23 pruebas).
- Ícono propio (tool/generar_icono_app.py) en web y Android; nombre, idioma y colores de la web corregidos.
- Firma de la versión final: clave en %USERPROFILE%\.android\mi_ciudad_limpia\upload-keystore.jks, contraseñas en android/key.properties (ambos fuera de git). SHA-1/256 de la versión final registrados en Firebase.
- Ruling: la clave de firma vive fuera del repositorio — si se pierde no se pueden publicar actualizaciones con la misma firma — costo si está mal: hay que respaldarla a mano.
- Accesibilidad: test/accesibilidad_test.dart (toques de 48 px, etiquetas, contraste WCAG AA) en Qué reciclar, Ajustes y Cerca de ti, claro y oscuro.
- Avisos web: falta la clave VAPID en lib/core/config.dart (paso del usuario en la consola).
