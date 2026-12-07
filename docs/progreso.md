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
- Avisos web activos con clave VAPID (lib/core/config.dart). Web republicada.

## Correcciones tras revisión de código (7 dic)
- Editar punto ahora maneja varios tramos de horario (agregar/quitar). Antes solo cargaba el primero: el admin que editaba el Punto Verde Central borraba el horario de la tarde. Validación `errorFranjas` en core/horario.dart con 5 pruebas (días vacíos, cierre antes de apertura, tramos que se cruzan).
- Un usuario que edita su punto ya no pierde `creadoEn` (set con merge).
- Escritorio: el ScrollController de la barra lateral se crea una vez y se libera.

## Fase 8 — Basura primero (7 dic)
Diseño: docs/superpowers/specs/2026-12-07-basura-primero-design.md. Plan: docs/superpowers/plans/2026-12-07-basura-primero.md.
- Objetivo corregido por el usuario: lo principal son basureros y rutas del carro; el reciclaje es un complemento.
- Pestañas: Mapa, Recolección (antes Rutas), Reciclaje (puntos con filtro por material + guía), Cuenta. Rutas /recoleccion y /reciclaje.
- Mapa: chips de capas (Basureros, Rutas cerca, Reciclaje) en vez de materiales; el material elegido en Reciclaje aparece como chip que se quita. Hoja "Aquí cerca": basurero más cercano (Cómo llegar, Reportar, 2 más), "El carro pasa por aquí" (rutas a 200 m o menos, solo turno), punto de reciclaje cercano.
- Detalle de basurero (/basurero/:id, id = posición en contenedores.json): capacidad, zona, distancia, Cómo llegar, Reportar lleno o dañado, rutas cercanas. Marcadores de basurero tocables.
- Reportes de basurero guardan idContenedor y nombrePunto "Basurero 3,2 m³, zona".
- Ajustes: claves nuevas capaBasureros/capaRutasCerca, encendidas por defecto.
- Corrección: chips seleccionados ilegibles (secondaryContainer/onSecondaryContainer en el tema); prueba de contraste del menú de capas.
- Ruling: no se muestran horas del carro — la web no tiene información vigente (lo único con horas es Urgente.bo de 2017) — costo si está mal: el usuario no ve un horario aproximado.
- Ruling: al abrir solo se dibujan las rutas a 200 m o menos — no saturar (fase 6) — costo si está mal: hay que encender turnos en el menú para ver más.
- Ruling: sin commits durante esta fase (pedido del usuario por el plazo).
- 106 pruebas, analyze limpio. Revisión visual por capturas renderizadas con las fuentes reales; falta revisión en Chrome por el usuario.
- "Aquí cerca" sigue al lugar: buscar una zona la elige; al mover el mapa más de 300 m aparece "Buscar en esta zona" (toma el nombre de la zona más próxima si está a menos de 1 km); "Usar mi ubicación" vuelve al usuario. Los detalles siguen midiendo la distancia desde el usuario (o el centro), no desde la zona elegida.
- Sin ubicación, la hoja muestra "Activa tu ubicación para ver el basurero más cercano a ti" con el botón "Usar mi ubicación".
- 116 pruebas, analyze limpio.

## Fase 9 — Pulido para el tribunal (P0, 7 dic)
- Página propia "Esta página no existe" (antes salía la de depuración de go_router en inglés con "GoException").
- Direcciones limpias en web (usePathUrlStrategy): /recoleccion, /basurero/12. Los enlaces viejos /rutas y /guia redirigen a /recoleccion y /reciclaje.
- Volver sin historial (enlace directo): volverOIrAlMapa() va al mapa en vez de fallar; las pantallas de "no existe" tienen botón de volver.
- Textos de Flutter en español (flutter_localizations): selector de hora, copiar/pegar, ayudas.
- Pantalla de carga en web/index.html (claro/oscuro, sin animación si se pide menos movimiento), con aviso a los 30 s o si falla la descarga; se quita con el evento flutter-first-frame.
- Corrección de despliegue: los .json se sirven con Cache-Control no-cache (una subida incompleta dejó HTML guardado como JSON en navegadores).
- Ruling: antes de cada despliegue se verifica que build/web tenga los 52 archivos — una compilación dejó 24 y la web quedó en blanco — costo si está mal: otra subida rota.
- 120 pruebas, analyze limpio. Verificado en local con firebase serve y Chrome sin ventana.
- Reglas endurecidas: cada colección acepta solo los campos que escribe la app, con límites de largo, materiales de una lista cerrada, horario de hasta 14 tramos y fechas que deben ser la hora del servidor; el usuario no puede firmar como revisor ni ponerse motivo de rechazo; el perfil valida nombre, tipo y preferencias (hasta 20 claves). 34 pruebas en el emulador (11 nuevas: forma de datos de la app que debe pasar y datos indebidos que deben fallar).
- Varias pestañas: con la caché de una sola pestaña, la segunda caía a memoria con un aviso en la consola (reproducido con dos pestañas reales vía DevTools Protocol). Ahora WebPersistentMultipleTabManager (ajustesFirestore) y prueba que lo protege.
- README reescrito para el tribunal: qué resuelve, arquitectura, decisiones, seguridad, pruebas, cómo ejecutar y limitaciones.
