# Basura primero — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Reorganizar la app para que abra mostrando basureros y rutas cercanas ("¿dónde tiro esto ahora?"), con detalle de basurero, y llevar el reciclaje a su propia pestaña.

**Architecture:** Se reutiliza lo que existe: `MapaEstado` gana tres capas (basureros, rutas cerca, reciclaje) y consultas cacheadas de lo cercano; la hoja del mapa pasa a un panel nuevo "Aquí cerca"; `PanelCercanos` y la guía se mudan a una pestaña "Reciclaje". Lógica nueva con pruebas; pantallas cubiertas por las pruebas de accesibilidad existentes.

**Tech Stack:** Flutter 3.47, provider, go_router, flutter_map 8, flutter_map_marker_cluster, flutter_test.

**Spec:** `docs/superpowers/specs/2026-12-07-basura-primero-design.md`

## Global Constraints

- Todo texto de la app en español, sin emojis ni signos de exclamación de relleno.
- Íconos solo de `IconosRegular` / `IconosFill` (`lib/core/iconos.dart`). Si se usa un nombre nuevo, regenerar con `bash tool/generar_iconos.sh` (Git Bash).
- Colores solo de `context.colores` (`ColoresApp`); tocables de al menos 48 px.
- Respetar `ajustes.animar(context)` en toda animación nueva.
- Sin cambios en Firestore, `firestore.rules` ni `assets/data/`.
- No mostrar horas de paso del carro: solo el turno, con el aviso "la Alcaldía no publica horas exactas".
- Radio de "rutas cerca": 200 m. Basureros en la hoja: el más cercano y 2 más.
- Formato: `dart format` con page_width 120. `flutter analyze` sin problemas al final de cada tarea.

## Review Focus

1. Sin permiso de ubicación: todo lo "cercano" usa el centro de La Paz y los textos dicen "del centro", nunca "de ti". (Tarea 6)
2. Datos municipales todavía cargando (`municipales == null`): la hoja y el detalle de basurero muestran "Cargando…", no fallan. (Tareas 5 y 6)
3. `/basurero/<id>` con id que no es número o fuera de rango: pantalla con "Este basurero no existe", no excepción. (Tarea 5)
4. Ninguna ruta a 200 m: la hoja lo dice y ofrece ir a Recolección. (Tarea 6)
5. "Ver en el mapa" desde Reciclaje con la capa de reciclaje apagada: la enciende, aplica el material y aparece el chip "Material x". (Tareas 4 y 7)

---

### Task 0: Guardar los arreglos previos

**Files:** ya modificados en el árbol de trabajo (`lib/core/horario.dart`, `lib/data/firestore_repos.dart`, `lib/features/mapa/pantalla_mapa.dart`, `lib/features/puntos/pantalla_editar_punto.dart`, `test/core/horario_test.dart`, `docs/progreso.md`) y la spec y este plan.

- [ ] **Step 1:** `flutter test` → `All tests passed!`
- [ ] **Step 2: Commit**
```bash
git add lib test docs
git commit -m "Horario con varios tramos al editar, creadoEn conservado, diseño y plan basura primero"
```

### Task 1: Chips legibles en modo oscuro

**Files:**
- Modify: `lib/core/tema/tema.dart` (agregar `chipTheme`)
- Test: `test/accesibilidad_test.dart`

**Interfaces:** Consumes `mostrarMenuCapas(BuildContext)` de `lib/features/mapa/menu_capas.dart`.

- [ ] **Step 1: Write the failing test** — en el bucle claro/oscuro de `test/accesibilidad_test.dart`:
```dart
testWidgets('Menú de capas es accesible (tema $tema)', (tester) async {
  await _revisar(
    tester,
    Builder(builder: (context) => Scaffold(
      body: Center(child: TextButton(onPressed: () => mostrarMenuCapas(context), child: const Text('Abrir'))),
    )),
    oscuro: oscuro,
    antes: (tester) async { await tester.tap(find.text('Abrir')); await tester.pumpAndSettle(); },
  );
});
```
Agregar a `_revisar` el parámetro opcional `Future<void> Function(WidgetTester)? antes`, que corre después del primer `pumpAndSettle` y antes de las pautas. `_revisar` debe usar datos con al menos una ruta con nombre para que la lista "Rutas por zona" no quede vacía.
- [ ] **Step 2:** `flutter test test/accesibilidad_test.dart` → FAIL en `textContrastGuideline` del tema oscuro (texto de chip seleccionado).
- [ ] **Step 3:** En `construirTema`, `chipTheme: ChipThemeData(labelStyle: textos.labelLarge?.copyWith(color: c.texto), secondaryLabelStyle: textos.labelLarge?.copyWith(color: c.texto), selectedColor: c.tinte, backgroundColor: c.superficie, side: BorderSide(color: c.linea))`. Si la pauta sigue fallando, la causa es el color de texto por estado del `FilterChip` de M3: fijar `labelStyle` en cada `FilterChip` de `menu_capas.dart` con `color: c.texto`.
- [ ] **Step 4:** `flutter test test/accesibilidad_test.dart` → PASS (claro y oscuro).
- [ ] **Step 5: Commit** `git commit -am "Chips legibles en modo oscuro"`

### Task 2: Ajustes con basureros y rutas cerca al abrir

**Files:**
- Modify: `lib/estado/ajustes.dart`, `lib/features/ajustes/pantalla_ajustes.dart:162-173`
- Test: `test/estado/ajustes_test.dart`

**Interfaces:** Produces en `Ajustes`: `bool capaBasureros = true`, `bool capaRutasCerca = true`, setters `nuevaCapaBasureros`, `nuevaCapaRutasCerca`; claves de `aMapa()` `'capaBasureros'`, `'capaRutasCerca'`. Se eliminan `capaContenedores`, `capaRutas` y sus setters.

- [ ] **Step 1: Write the failing tests** — reemplazar el primer test:
```dart
test('por defecto el mapa abre con basureros y rutas cercanas', () async {
  final a = Ajustes(await SharedPreferences.getInstance());
  expect(a.capaBasureros, isTrue);
  expect(a.capaRutasCerca, isTrue);
});

test('el valor viejo "apagado" no se arrastra a las claves nuevas', () async {
  SharedPreferences.setMockInitialValues({'ajuste_capaContenedores': false, 'ajuste_capaRutas': false});
  final a = Ajustes(await SharedPreferences.getInstance());
  a.aplicarMapa({'capaContenedores': false, 'capaRutas': false});
  expect(a.capaBasureros, isTrue);
  expect(a.capaRutasCerca, isTrue);
});
```
- [ ] **Step 2:** `flutter test test/estado/ajustes_test.dart` → FAIL (getters no definidos).
- [ ] **Step 3:** Renombrar campos, claves y setters según Interfaces. En Ajustes: interruptores "Mostrar basureros al abrir" / "Contenedores de basura común" y "Mostrar rutas cercanas al abrir" / "Recorridos del carro a menos de 200 m". Arreglar usos en `mapa_estado.dart` (solo compilar; la lógica nueva es la Tarea 4).
- [ ] **Step 4:** `flutter test` → PASS.
- [ ] **Step 5: Commit** `git commit -am "Ajustes: basureros y rutas cercanas encendidos al abrir"`

### Task 3: Basureros más cercanos

**Files:**
- Modify: `lib/data/consultas.dart`
- Test: `test/data/consultas_test.dart`

**Interfaces:** Produces:
```dart
class ContenedorCercano {
  const ContenedorCercano(this.indice, this.contenedor, this.distancia);
  final int indice;          // posición en DatosMunicipales.contenedores = id de /basurero/:id
  final Contenedor contenedor;
  final double distancia;    // metros
}
List<ContenedorCercano> contenedoresCercanos(List<Contenedor> contenedores, LatLng origen, {int limite = 3});
```

- [ ] **Step 1: Write the failing tests**
  - `'devuelve los más cercanos en orden y con su índice'`: tres contenedores a ~300 m, ~100 m y ~200 m del origen (en ese orden en la lista) → `indice` `[1, 2, 0]`, distancias crecientes.
  - `'respeta el límite'`: 5 contenedores, `limite: 2` → longitud 2.
  - `'lista vacía devuelve vacío'`.
- [ ] **Step 2:** `flutter test test/data/consultas_test.dart` → FAIL (no definido).
- [ ] **Step 3:** Implementar con `distanciaMetros`; ordenar por distancia y tomar `limite`.
- [ ] **Step 4:** `flutter test test/data/consultas_test.dart` → PASS.
- [ ] **Step 5: Commit** `git commit -am "Consulta de basureros más cercanos"`

### Task 4: Capas del mapa en MapaEstado

**Files:**
- Modify: `lib/estado/mapa_estado.dart`
- Test: `test/estado/mapa_estado_test.dart`

**Interfaces:**
- Consumes: `contenedoresCercanos`, `ContenedorCercano` (Tarea 3); `ajustes.capaBasureros`, `ajustes.capaRutasCerca` (Tarea 2).
- Produces en `MapaEstado`:
  - `bool capaBasureros`, `bool capaRutasCerca`, `bool capaReciclaje = true`; `alternarBasureros()`, `alternarRutasCerca()`, `alternarReciclaje()`. Se eliminan `capaContenedores` y `alternarContenedores`.
  - `List<ContenedorCercano> get basurerosCercanos` (3, desde `referencia`; cache invalidada cuando cambian `referencia` o `municipales`).
  - `List<RutaCercana> get rutasPorAqui` (radio 200 m desde `referencia`, misma cache).
  - `Contenedor? contenedor(int indice)` (null si fuera de rango o sin datos).
  - `rutasVisibles` = filtradas por turno/servicio + fijadas + (si `capaRutasCerca`) las de `rutasPorAqui`, sin repetidas.
  - `void verReciclajeEnMapa(FiltroResiduo f)`: `filtro = f`, `capaReciclaje = true`, un solo `notifyListeners()`.
  - `turnos` arranca vacío (ya no depende de un ajuste).

- [ ] **Step 1: Write the failing tests** — en `_estado()`, la ruta `A` tiene una línea que pasa a ~50 m de `centroLaPaz` y la `B` una a ~2 km; agregar 4 contenedores (uno a ~80 m, uno fuera de rango no importa). Reemplazar `'el mapa abre sin rutas ni basureros'` por:
  - `'al abrir se ven basureros y solo las rutas que pasan cerca'`: `capaBasureros` true; `rutasVisibles.map((r) => r.codigo)` == `['A']`.
  - `'apagar rutas cerca las quita del mapa'`.
  - `'basurerosCercanos trae 3 ordenados por distancia'`.
  - `'contenedor fuera de rango devuelve null'`: `contenedor(-1)`, `contenedor(999)` → null.
  - `'verReciclajeEnMapa enciende la capa y aplica el material'`: tras `alternarReciclaje()` (apagada), `verReciclajeEnMapa(FiltroResiduo.vidrio)` → `capaReciclaje` true, `filtro` vidrio.
  - `'una ruta cercana no se repite al elegir su turno'`: `alternarTurno(Turno.manana)` → `rutasVisibles` tiene `A` una sola vez.
- [ ] **Step 2:** `flutter test test/estado/mapa_estado_test.dart` → FAIL.
- [ ] **Step 3:** Implementar según Interfaces. La cache se guarda con la clave `(referencia, municipales)`; `ubicar()` y la carga de datos ya llaman `notifyListeners()`.
- [ ] **Step 4:** `flutter test` → PASS (arreglar `menu_capas.dart` y `mapa_base.dart` solo para que compilen con los nombres nuevos).
- [ ] **Step 5: Commit** `git commit -am "Capas basureros, rutas cerca y reciclaje en el estado del mapa"`

### Task 5: Detalle de basurero y reporte de basurero

**Files:**
- Create: `lib/features/basurero/pantalla_basurero.dart`
- Modify: `lib/app.dart` (ruta `/basurero/:id`, con `parentNavigatorKey: _raiz`), `lib/features/mapa/mapa_base.dart` (marcador de basurero tocable), `lib/features/mapa/pantalla_mapa.dart` (abrir detalle), `lib/features/reportes/pantalla_reportar.dart`, `lib/data/firestore_repos.dart` (`ReportesFirestore.crear`)
- Test: `test/features/pantalla_basurero_test.dart`

**Interfaces:**
- Consumes: `MapaEstado.contenedor(int)`, `rutasCercanas(...)` de `consultas.dart`.
- Produces:
  - `PantallaBasurero({required String idBasurero})`.
  - `MapaBase` gana `ValueChanged<int>? alTocarBasurero` (índice del contenedor).
  - `PantallaReportar({String? idPunto, int? idBasurero})`; ruta `/reportar?basurero=<id>`.
  - `ReportesFirestore.crear(..., {PuntoReciclaje? punto, int? idContenedor, String? nombreLugar})`: guarda `idContenedor` y `nombrePunto: nombreLugar ?? punto?.nombre`.

- [ ] **Step 1: Write the failing widget tests** (montar con `ChangeNotifierProvider` de `Ajustes` y `MapaEstado` como en `accesibilidad_test.dart`; `DatosMunicipales` con un contenedor `capacidad: '3,2 m³', zona: 'Sopocachi', macrodistrito: 'Cotahuma'` y una ruta con nombre a ~50 m). Si el mapa de baldosas molesta en la prueba, la pantalla recibe `bool conMapa = true` y la prueba pasa `false`.
  - `'muestra capacidad, zona y aviso de no reciclar'`: textos `'3,2 m³'`, `'Sopocachi'`, `'No es para reciclar'` presentes; botones `'Cómo llegar'` y `'Reportar lleno o dañado'`.
  - `'muestra las rutas que pasan cerca con su turno'`: título de la ruta y `'Turno noche'`.
  - `'id inválido muestra que no existe'`: `idBasurero: 'abc'` y `'999'` → `'Este basurero no existe'`.
  - `'sin datos todavía muestra cargando'`: `datos` es un `Completer().future` sin completar → `'Cargando…'`.
  - Agregar `PantallaBasurero` a `test/accesibilidad_test.dart` (claro y oscuro).
- [ ] **Step 2:** `flutter test test/features/pantalla_basurero_test.dart` → FAIL.
- [ ] **Step 3:** Implementar la pantalla con la misma estructura que `pantalla_detalle.dart` (mapa arriba en teléfono, barra lateral en ancho ≥ 900; "Cómo llegar" con la misma URL de Google Maps). Título "Basurero de basura común"; línea "Capacidad 3,2 m³"; "Zona Sopocachi, macrodistrito Cotahuma"; distancia como en el detalle de punto ("del centro" sin ubicación). Sección "El carro pasa por aquí" con `rutasCercanas(..., radioMetros: 200)` desde la ubicación del basurero y el aviso de horas. Marcador: `GestureDetector` alrededor de `MarcadorBasura` en `_basura()` (la lista sigue cacheada; el callback se lee de `widget` al tocar). `PantallaReportar` con `idBasurero`: ubicación del basurero, tipo inicial `contenedorLleno`, texto "Sobre: Basurero 3,2 m³, Sopocachi", y `nombreLugar` con ese mismo texto.
- [ ] **Step 4:** `flutter test` → PASS.
- [ ] **Step 5: Commit** `git commit -am "Detalle de basurero y reporte desde el basurero"`

### Task 6: Mapa con capas y hoja "Aquí cerca"

**Files:**
- Create: `lib/features/mapa/panel_aqui_cerca.dart`
- Modify: `lib/features/mapa/pantalla_mapa.dart` (chips de capas en lugar de `_FilaFiltros`; hoja y barra lateral usan `PanelAquiCerca`), `lib/features/mapa/mapa_base.dart` (puntos solo si `capaReciclaje`; basureros si `capaBasureros`), `lib/features/mapa/menu_capas.dart` (orden: Basureros, Rutas, Reciclaje; interruptor "Rutas que pasan cerca"; leyenda con basura común primero)
- Test: `test/features/panel_aqui_cerca_test.dart`, `test/accesibilidad_test.dart`

**Interfaces:**
- Consumes: `basurerosCercanos`, `rutasPorAqui`, `cercanos`, capas y `alternar*` (Tarea 4); ruta `/basurero/:id` (Tarea 5).
- Produces: `PanelAquiCerca({required ScrollController scroll, required ValueChanged<PuntoReciclaje> alElegirPunto, required ValueChanged<int> alElegirBasurero, bool conAsa = false})`.

Contenido de la hoja, en este orden:
1. Título "Cerca de ti" / "Cerca del centro".
2. "Basurero más cercano": fila grande (distancia, capacidad, zona; botones "Cómo llegar" y "Reportar"); debajo "2 más cerca: 180 m, 240 m", cada uno tocable.
3. "El carro pasa por aquí": hasta 3 rutas de `rutasPorAqui` con color de turno, título y "Turno noche"; tocar una la resalta (`resaltarRuta`). Sin rutas: "Ningún recorrido registrado pasa a menos de 200 m." y botón "Ver recolección" (`context.go('/recoleccion')`). Siempre el aviso corto: "La Alcaldía no publica horas exactas."
4. "Para reciclar": el punto más cercano de `cercanos` y "Ver más" (`context.go('/reciclaje')`).
5. Botón "Reportar un problema" (`/reportar`).

Chips de capas arriba del mapa (misma forma que `_ChipFiltro`): "Basureros", "Rutas cerca", "Reciclaje"; y, si `filtro != FiltroResiduo.todo`, un chip "<material> x" que llama `elegirFiltro(FiltroResiduo.todo)`.

- [ ] **Step 1: Write the failing widget tests**
  - `'el basurero más cercano va primero'`: el texto "Basurero más cercano" aparece antes (posición vertical menor) que "El carro pasa por aquí" y "Para reciclar".
  - `'sin ubicación dice "del centro"'`: aparece "Cerca del centro"; no aparece "de ti".
  - `'sin rutas cerca ofrece ver recolección'`: rutas lejanas → texto "Ningún recorrido registrado pasa a menos de 200 m." y botón "Ver recolección".
  - `'datos cargando no falla'`: `datos` sin completar → "Cargando…".
  - En `accesibilidad_test.dart`: reemplazar el caso de `PanelCercanos` en la hoja por `PanelAquiCerca` (claro y oscuro).
- [ ] **Step 2:** `flutter test test/features/panel_aqui_cerca_test.dart` → FAIL.
- [ ] **Step 3:** Implementar según el contenido de arriba. Animación de entrada solo si `ajustes.animar(context)`, como en `PanelCercanos`.
- [ ] **Step 4:** `flutter test` → PASS.
- [ ] **Step 5: Commit** `git commit -am "Mapa basura primero: capas y hoja Aquí cerca"`

### Task 7: Pestañas Recolección y Reciclaje

**Files:**
- Create: `lib/features/reciclaje/pantalla_reciclaje.dart`
- Modify: `lib/features/guia/pantalla_guia.dart` (extraer `ContenidoGuia` sin `Scaffold`; `_verEnMapa` usa `verReciclajeEnMapa`), `lib/features/mapa/panel_cercanos.dart` (acceso rápido solo "Registrar punto"; título "Dónde reciclar"; chips de material arriba de la lista), `lib/features/navegacion/estructura_principal.dart`, `lib/app.dart` (`/rutas` → `/recoleccion`, `/guia` → `/reciclaje`), `lib/features/rutas/pantalla_rutas.dart` (título "Recolección")
- Test: `test/accesibilidad_test.dart`, `test/features/pantalla_reciclaje_test.dart`

**Interfaces:**
- Consumes: `verReciclajeEnMapa(FiltroResiduo)` (Tarea 4).
- Produces: `PantallaReciclaje()`; `ContenidoGuia()`.

Pestañas: Mapa (`mapTrifold`), Recolección (`truck`), Reciclaje (`recycle`), Cuenta (`userCircle`). `EstructuraPrincipal._ir` sigue quitando el resalte al salir del índice 1.

`PantallaReciclaje`: `AppBar` "Reciclaje" y control segmentado (mismo estilo que `_Segmentos` de Ajustes, extraído a `componentes.dart` como `Segmentos<T>`) con "Dónde reciclar" y "Qué reciclar". "Dónde reciclar" = `PanelCercanos` con chips de material (los `FiltroResiduo`) y botón "Ver en el mapa" que llama `verReciclajeEnMapa(filtro)` y `context.go('/')`.

- [ ] **Step 1: Write the failing tests**
  - `'Reciclaje abre en Dónde reciclar y cambia a Qué reciclar'`: aparece "Dónde reciclar" seleccionado y un punto de la lista; tocar "Qué reciclar" muestra "¿Dónde va esto?".
  - `'elegir un material filtra la lista'`.
  - En `accesibilidad_test.dart`: `PantallaReciclaje` en lugar de `PantallaGuia` (claro y oscuro).
- [ ] **Step 2:** `flutter test test/features/pantalla_reciclaje_test.dart` → FAIL.
- [ ] **Step 3:** Implementar; mover `_Segmentos` de `pantalla_ajustes.dart` a `componentes.dart` como `Segmentos<T>` y usarlo en ambos lados.
- [ ] **Step 4:** `flutter test` → PASS; `flutter analyze` → sin problemas.
- [ ] **Step 5: Commit** `git commit -am "Pestañas Recolección y Reciclaje"`

### Task 8: Verificación y registro

**Files:** `docs/progreso.md`, `lib/core/iconos.dart` (si hace falta)

- [ ] **Step 1:** `bash tool/generar_iconos.sh` si alguna tarea usó un ícono nuevo; `flutter analyze` → `No issues found!`; `flutter test` → `All tests passed!`.
- [ ] **Step 2:** `flutter run -d chrome` y revisar a mano, en ancho de escritorio y en vista de teléfono (F12, Ctrl+Shift+M), claro y oscuro: abre con basureros y rutas cercanas; la hoja empieza por el basurero; tocar un basurero abre su detalle; chips del menú de capas legibles; pestaña Reciclaje con sus dos secciones; "Ver en el mapa" lleva al mapa con el material.
- [ ] **Step 3:** Agregar a `docs/progreso.md` una sección "Fase 8 — Basura primero" con lo hecho y las decisiones del constructor listadas en la spec.
- [ ] **Step 4: Commit** `git commit -am "Registro de la fase 8: basura primero"`
