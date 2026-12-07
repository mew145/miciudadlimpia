import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_marker_cluster/flutter_map_marker_cluster.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../core/tema/colores.dart';
import '../../data/modelos.dart';
import '../../estado/ajustes.dart';
import '../../estado/mapa_estado.dart';
import '../comun/componentes.dart';

/// Mapa con las tres capas: rutas del carro, contenedores comunes y puntos
/// de reciclaje, más la ubicación del usuario.
///
/// Rendimiento: los marcadores de basureros y las líneas de rutas se arman
/// una sola vez y se reutilizan mientras no cambien sus datos o filtros.
class MapaBase extends StatefulWidget {
  const MapaBase({
    super.key,
    required this.controlador,
    required this.alTocarPunto,
    this.puntoSeleccionado,
    this.alTocarMapa,
    this.alTocarBasurero,
    this.alMoverMapa,
    this.basureroResaltado,
    this.centroInicial,
    this.zoomInicial = 15,
  });

  final MapController controlador;
  final ValueChanged<PuntoReciclaje> alTocarPunto;
  final PuntoReciclaje? puntoSeleccionado;
  final LatLng? centroInicial;
  final double zoomInicial;
  final ValueChanged<LatLng>? alTocarMapa;

  /// Centro del mapa cada vez que el usuario lo mueve con el dedo.
  final ValueChanged<LatLng>? alMoverMapa;

  /// Recibe la posición del basurero en los datos municipales.
  final ValueChanged<int>? alTocarBasurero;

  /// Basurero que se marca más grande (detalle de basurero).
  final LatLng? basureroResaltado;

  @override
  State<MapaBase> createState() => _MapaBaseState();
}

class _MapaBaseState extends State<MapaBase> {
  List<Contenedor>? _contenedoresOrigen;
  List<Marker> _marcadoresBasura = const [];

  Object? _claveRutas;
  List<Polyline> _lineas = const [];

  List<Marker> _basura(List<Contenedor> contenedores) {
    if (!identical(contenedores, _contenedoresOrigen)) {
      _contenedoresOrigen = contenedores;
      _marcadoresBasura = [
        for (final (i, c) in contenedores.indexed)
          Marker(
            point: c.ubicacion,
            // 20 px de dibujo dentro de un área tocable más cómoda.
            width: 32,
            height: 32,
            child: Semantics(
              button: true,
              label: 'Basurero de basura común${c.capacidad == null ? '' : ', ${c.capacidad}'}',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                // Se lee del widget al tocar: la lista se arma una sola vez.
                onTap: () => widget.alTocarBasurero?.call(i),
                child: const Center(child: SizedBox(width: 20, height: 20, child: MarcadorBasura())),
              ),
            ),
          ),
      ];
    }
    return _marcadoresBasura;
  }

  List<Polyline> _polilineas(List<Ruta> rutas, Ruta? activa, ColoresApp c, Color Function(Ruta) colorDe) {
    final clave = (rutas, activa, c.oscuro, c.turnoNoche);
    if (clave != _claveRutas) {
      _claveRutas = clave;
      _lineas = [
        for (final r in rutas)
          for (final linea in r.lineas)
            Polyline(
              points: linea,
              strokeWidth: identical(r, activa) ? 6 : 3,
              color: colorDe(r).withValues(alpha: activa == null ? 0.85 : (identical(r, activa) ? 1 : 0.2)),
              // El borde duplica el dibujo de cada línea: solo en la ruta resaltada.
              borderStrokeWidth: identical(r, activa) ? 2.5 : 0,
              borderColor: c.oscuro ? const Color(0xFF141C18) : Colors.white,
              strokeCap: StrokeCap.round,
              strokeJoin: StrokeJoin.round,
            ),
      ];
    }
    return _lineas;
  }

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<MapaEstado>();
    final ajustes = context.watch<Ajustes>();
    final c = context.colores;
    final animar = ajustes.animar(context);

    // Tiles de OpenStreetMap (gratis, sin clave) con filtros de color propios.
    final filtroTiles = switch (ajustes.estiloMapa) {
      EstiloMapa.automatico => c.oscuro ? _matrizOscura : _matrizSuave,
      EstiloMapa.claro => _matrizSuave,
      EstiloMapa.oscuro => _matrizOscura,
      EstiloMapa.estandar => null,
    };
    // El filtro va por baldosa: envolver toda la capa en ColorFiltered deja
    // el mapa en blanco en la versión web.
    final tiles = TileLayer(
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      userAgentPackageName: 'com.miciudadlimpia.app',
      maxZoom: 19,
      keepBuffer: 3,
      panBuffer: 1,
      tileBuilder: filtroTiles == null
          ? null
          : (context, tile, _) => ColorFiltered(colorFilter: ColorFilter.matrix(filtroTiles), child: tile),
    );

    final activa = estado.rutaActiva;
    final visibles = estado.rutasVisibles;
    final rutas = activa == null || visibles.contains(activa) ? visibles : [...visibles, activa];

    return FlutterMap(
      mapController: widget.controlador,
      options: MapOptions(
        initialCenter: widget.centroInicial ?? estado.referencia,
        initialZoom: widget.zoomInicial,
        minZoom: 11,
        maxZoom: 19,
        backgroundColor: c.fondo,
        cameraConstraint: CameraConstraint.contain(
          bounds: LatLngBounds(const LatLng(-16.75, -68.30), const LatLng(-16.25, -67.90)),
        ),
        onTap: widget.alTocarMapa == null ? null : (_, punto) => widget.alTocarMapa!(punto),
        onPositionChanged: (camara, conGesto) {
          if (conGesto) widget.alMoverMapa?.call(camara.center);
        },
      ),
      children: [
        tiles,
        if (rutas.isNotEmpty)
          PolylineLayer(
            polylines: _polilineas(
              rutas,
              activa,
              c,
              (r) => (estado.estaFijada(r) ? estado.colorRuta(r) : null) ?? c.colorTurno(r.turno),
            ),
            simplificationTolerance: 0.6,
          ),
        if (estado.capaBasureros && estado.municipales != null)
          MarkerClusterLayerWidget(
            options: MarkerClusterLayerOptions(
              maxClusterRadius: 90,
              size: const Size(60, 30),
              computeSize: (m) => Size(48 + '${m.length}'.length * 9.0, 30),
              disableClusteringAtZoom: 18,
              showPolygon: false,
              spiderfyCluster: false,
              zoomToBoundsOnClick: true,
              animationsOptions: animar
                  ? const AnimationsOptions()
                  : const AnimationsOptions(
                      zoom: Duration.zero,
                      fitBound: Duration.zero,
                      centerMarker: Duration.zero,
                      spiderfy: Duration.zero,
                    ),
              markers: _basura(estado.municipales!.contenedores),
              builder: (context, marcadores) => GrupoBasura(marcadores.length),
            ),
          ),
        MarkerLayer(
          markers: [
            if (widget.basureroResaltado != null)
              Marker(point: widget.basureroResaltado!, width: 34, height: 34, child: const MarcadorBasura()),
            // Con la capa de reciclaje apagada solo se ve el punto abierto.
            for (final p in estado.puntosVisibles)
              if (estado.capaReciclaje || identical(p, widget.puntoSeleccionado))
                Marker(
                  point: p.ubicacion,
                  width: MarcadorPunto.ancho,
                  height: MarcadorPunto.alto,
                  child: _MarcadorTocable(
                    punto: p,
                    activo: estado.filtro.acepta(p.tipos),
                    seleccionado: identical(p, widget.puntoSeleccionado),
                    animar: animar,
                    alTocar: () => widget.alTocarPunto(p),
                  ),
                ),
            if (estado.ubicacion != null)
              Marker(point: estado.ubicacion!, width: 28, height: 28, child: const _PuntoUbicacion()),
          ],
        ),
        SimpleAttributionWidget(
          source: const Text('OpenStreetMap. Datos: GAMLP – SIT'),
          backgroundColor: c.superficie.withValues(alpha: 0.85),
          alignment: Alignment.bottomRight,
        ),
      ],
    );
  }
}

class _MarcadorTocable extends StatelessWidget {
  const _MarcadorTocable({
    required this.punto,
    required this.activo,
    required this.seleccionado,
    required this.animar,
    required this.alTocar,
  });

  final PuntoReciclaje punto;
  final bool activo;
  final bool seleccionado;
  final bool animar;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final duracion = animar ? const Duration(milliseconds: 260) : Duration.zero;
    return Semantics(
      button: true,
      label: '${punto.nombre}. ${punto.categoria.nombre}.',
      child: GestureDetector(
        onTap: activo ? alTocar : null,
        child: AnimatedOpacity(
          opacity: activo ? 1 : 0.18,
          duration: duracion,
          child: AnimatedScale(
            scale: activo ? 1 : 0.75,
            duration: duracion,
            curve: Curves.easeOutBack,
            child: RepaintBoundary(
              child: MarcadorPunto(punto: punto, seleccionado: seleccionado),
            ),
          ),
        ),
      ),
    );
  }
}

class _PuntoUbicacion extends StatelessWidget {
  const _PuntoUbicacion();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Tu ubicación',
      child: Container(
        decoration: BoxDecoration(color: ColoresApp.ubicacion.withValues(alpha: 0.22), shape: BoxShape.circle),
        alignment: Alignment.center,
        child: Container(
          width: 15,
          height: 15,
          decoration: BoxDecoration(
            color: ColoresApp.ubicacion,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2.5),
          ),
        ),
      ),
    );
  }
}

// Mapa claro con poca saturación: el fondo se calma y resaltan marcadores y rutas.
const _s = 0.35, _lr = 0.2126, _lg = 0.7152, _lb = 0.0722;
const _matrizSuave = <double>[
  _lr * (1 - _s) + _s, _lg * (1 - _s), _lb * (1 - _s), 0, 6, //
  _lr * (1 - _s), _lg * (1 - _s) + _s, _lb * (1 - _s), 0, 6, //
  _lr * (1 - _s), _lg * (1 - _s), _lb * (1 - _s) + _s, 0, 6, //
  0, 0, 0, 1, 0,
];

// Mapa oscuro: escala de grises invertida con un tinte verde, para que el
// fondo quede cerca de #1C2420 y los textos del mapa sigan legibles.
const _a = 0.864;
const _matrizOscura = <double>[
  -_a * _lr, -_a * _lg, -_a * _lb, 0, 230, //
  -_a * _lr, -_a * _lg, -_a * _lb, 0, 238, //
  -_a * _lr, -_a * _lg, -_a * _lb, 0, 234, //
  0, 0, 0, 1, 0,
];
