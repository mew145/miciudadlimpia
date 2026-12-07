# Reorganización "basura primero" — diseño

Fecha: 7 dic 2026. Entrega del proyecto: 11 dic 2026.

## Intención

El objetivo de Mi Ciudad Limpia es **centralizar la información de los contenedores de basura y de las rutas del carro recolector** de La Paz, para que la población sepa dónde hay basureros y qué carro pasa por su zona. El reciclaje es un complemento importante, pero no lo principal.

Hoy la app está organizada al revés: abre solo con puntos de reciclaje, los filtros de arriba son materiales de reciclaje, "Cerca de ti" lista solo puntos de reciclaje y los basureros no se pueden tocar.

La pregunta que la app debe contestar primero al abrirla (decidido por el usuario): **"¿dónde tiro esto ahora?"**, es decir, el basurero más cercano. Justo después: qué carro pasa por aquí.

## Objetivos

- Al abrir, el mapa muestra basureros y la hoja inferior empieza por el basurero más cercano.
- Cada basurero se puede tocar y tiene un detalle corto (decidido por el usuario).
- Las rutas que pasan cerca se ven sin buscarlas.
- El reciclaje sigue completo, en su propia pestaña.

## No objetivos

- Horas o días de paso del carro. La API del GAMLP solo trae el turno, y en la web no hay información vigente y confiable (lo único con horas es una nota de 2017; desde agosto de 2026 La Paz Limpia está cambiando frecuencias). Se mantiene el aviso "la Alcaldía no publica horas exactas".
- Cambios de identidad visual, pantalla de bienvenida o rediseño completo.
- Cambios en Firestore, reglas o datos.

## Anti-objetivos

- Volver a saturar el mapa: en la fase 6 el usuario pidió quitar saturación. No se encienden las 26 rutas de toda la ciudad al abrir.
- Inventar información (horarios, materiales) que la Alcaldía no publica.

## Restricciones

- Quedan 4 días hasta la entrega; el trabajo debe caber en 1 a 1,5 días.
- Todo sale de los datos ya incluidos en la app (`assets/data/`). Sin servicios nuevos.
- Se conservan las convenciones del proyecto: español, Phosphor, `ColoresApp`, provider, go_router, pruebas en la lógica.

## Enfoques considerados

- **A. Reordenar sobre lo que ya existe (elegido por el usuario).** Cambian los valores por defecto, las capas, la hoja inferior y las pestañas, y se agrega el detalle de basurero. Reutiliza `MapaBase`, `PanelCercanos`, la pestaña Rutas y la guía. 1 a 1,5 días.
- B. Solo cambiar los valores por defecto y el orden de la hoja. Medio día, pero los filtros de material seguirían mandando en la pantalla principal.
- C. Rediseño completo. No cabe antes del 11 dic.

## Diseño

### Pestañas
`Mapa | Recolección | Reciclaje | Cuenta`

- **Mapa**: basura primero (ver abajo).
- **Recolección**: la pestaña Rutas actual, renombrada. Sin cambios de contenido.
- **Reciclaje**: reemplaza "Qué reciclar". Dos secciones con un control segmentado arriba:
  - *Dónde reciclar*: chips de material (los que hoy están en el mapa) y la lista de puntos de reciclaje cercanos (la lista actual de `PanelCercanos`). Botones "Registrar punto" y "Ver en el mapa" (este último va al mapa con la capa de reciclaje encendida y el material elegido).
  - *Qué reciclar*: la guía actual, sin cambios.

### Mapa
```
[ Buscar zona, calle o punto ]
( Basureros ) ( Rutas cerca ) ( Reciclaje )  [Plástico x]   <- capas
                                              ^ solo si hay filtro de material activo
Hoja "Aquí cerca":
  Basurero más cercano     120 m, 3,2 m³, Sopocachi     [Cómo llegar] [Reportar]
    + 2 más cerca: 180 m, 240 m
  El carro pasa por aquí   Turno noche, Sopocachi Bajo...   (rutas a <= 200 m)
  Para reciclar            Isla verde, 450 m     Ver más >  (va a la pestaña Reciclaje)
  [ Reportar un problema ]
```
- Los chips de arriba son **capas** (encender o apagar), ya no materiales.
  - *Basureros*: encendida por defecto.
  - *Rutas cerca*: encendida por defecto; dibuja solo las rutas que pasan a 200 m o menos de la ubicación (o del centro si no hay ubicación). Evita saturar. El menú de capas sigue permitiendo turnos completos y "Rutas por zona".
  - *Reciclaje*: encendida por defecto (son 125 puntos, no saturan).
- Si hay un filtro de material activo (elegido desde la pestaña Reciclaje), aparece un chip "Plástico x" para quitarlo.
- Menú de capas: mismo contenido, reordenado: Basureros, Rutas y Reciclaje. La leyenda también: basura común primero.
- Escritorio: la barra lateral muestra el mismo contenido que la hoja.
- "Registrar punto" sale de la hoja del mapa: queda en la pestaña Reciclaje y en Cuenta.

### Detalle de basurero (nuevo)
Ruta `/basurero/:id`, donde `id` es la posición del contenedor en `contenedores.json` (los contenedores no traen id propio; la posición es estable mientras no se regeneren los datos).

Contenido: "Basurero de basura común", capacidad, zona y macrodistrito, distancia (y minutos a pie), mapa pequeño con el basurero marcado, "Cómo llegar" (igual que el detalle de punto), "Reportar lleno o dañado", y las rutas que pasan a 200 m o menos de ese basurero con su turno. Nota: "No es para reciclar".

Los marcadores de basurero en el mapa se vuelven tocables y abren este detalle.

### Reportes
`/reportar?basurero=<id>` usa la ubicación del basurero, preselecciona "Contenedor lleno" y guarda en el reporte `nombrePunto` = "Basurero 3,2 m³, Sopocachi" e `idContenedor`. Las reglas de `reportes` no restringen campos extra, no hace falta cambiarlas.

### Ajustes
- "Mostrar contenedores al abrir" y "Mostrar rutas al abrir" pasan a ser verdaderos por defecto.
- Las claves cambian (`capaBasureros`, `capaRutasCerca`) para que quien ya guardó el valor anterior (apagado) vea el nuevo comportamiento, tanto en el dispositivo como en `usuarios/{uid}.preferencias`. Decisión del constructor (ver abajo).

### Corrección incluida
En modo oscuro, los chips seleccionados del menú de capas casi no se leen. Se define un `chipTheme` en `tema.dart` con texto de color `texto` en ambos estados.

## Lógica nueva con pruebas
- `contenedoresCercanos(contenedores, origen, {limite})`: los N más cercanos con distancia (en `consultas.dart`).
- Rutas "cerca" visibles en el mapa: derivadas de `rutasCercanas` con 200 m, cacheadas por referencia.
- Ajustes: nuevos valores por defecto y claves nuevas.
- `MapaEstado`: capas Basureros, Rutas cerca y Reciclaje; quitar filtro de material.

## Qué decidió el usuario
- Enfoque A.
- Basurero tocable con detalle corto.
- Al abrir manda el basurero más cercano; el carro va justo debajo.
- No poner horas sin fuente confiable.

## Decisiones del constructor (Claude), corregibles
- Rutas al abrir: solo las cercanas (200 m), no todas, por el pedido de no saturar de la fase 6.
- La capa de reciclaje se mantiene encendida al abrir.
- Id de basurero = posición en el archivo.
- Claves de ajustes nuevas para que el cambio de valores por defecto llegue a todos.
- "Registrar punto" se va de la hoja del mapa a la pestaña Reciclaje.
- La pestaña se llama "Recolección" (ícono de camión) y la otra "Reciclaje".

## Fuera de alcance, para avisar
- El informe del proyecto está escrito en torno al reciclaje; su enfoque debe actualizarse a "basura y recolección primero, reciclaje como complemento". Lo actualiza el usuario.
