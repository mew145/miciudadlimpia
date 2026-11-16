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
class MapaBase extends StatelessWidget {
  const MapaBase({
    super.key,
    required this.controlador,
    required this.alTocarPunto,
    this.puntoSeleccionado,
    this.alTocarMapa,
    this.centroInicial,
    this.zoomInicial = 15,
  });

  final MapController controlador;
  final ValueChanged<PuntoReciclaje> alTocarPunto;
  final PuntoReciclaje? puntoSeleccionado;
  final LatLng? centroInicial;
  final double zoomInicial;
  final ValueChanged<LatLng>? alTocarMapa;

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

    final rutas = estado.municipales?.rutas ?? const <Ruta>[];
    final activa = estado.rutaActiva;

    return FlutterMap(
      mapController: controlador,
      options: MapOptions(
        initialCenter: centroInicial ?? estado.referencia,
        initialZoom: zoomInicial,
        minZoom: 11,
        maxZoom: 19,
        backgroundColor: c.fondo,
        cameraConstraint: CameraConstraint.contain(
          bounds: LatLngBounds(const LatLng(-16.75, -68.30), const LatLng(-16.25, -67.90)),
        ),
        onTap: alTocarMapa == null ? null : (_, punto) => alTocarMapa!(punto),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.miciudadlimpia.app',
          maxZoom: 19,
          tileBuilder: filtroTiles == null
              ? null
              : (context, tile, _) => ColorFiltered(colorFilter: ColorFilter.matrix(filtroTiles), child: tile),
        ),
        if (estado.capaRutas || activa != null)
          PolylineLayer(
            polylines: [
              for (final r in rutas)
                if (estado.capaRutas || identical(r, activa))
                  for (final linea in r.lineas)
                    Polyline(
                      points: linea,
                      strokeWidth: identical(r, activa) ? 6 : 3,
                      color: c
                          .colorTurno(r.turno)
                          .withValues(alpha: activa == null ? 0.8 : (identical(r, activa) ? 1 : 0.2)),
                      borderStrokeWidth: identical(r, activa) ? 2.5 : 1,
                      borderColor: c.oscuro ? const Color(0xFF141C18) : Colors.white,
                      strokeCap: StrokeCap.round,
                      strokeJoin: StrokeJoin.round,
                    ),
            ],
          ),
        if (estado.capaContenedores && estado.municipales != null)
          MarkerClusterLayerWidget(
            options: MarkerClusterLayerOptions(
              maxClusterRadius: 90,
              size: const Size(56, 30),
              computeSize: (m) => Size(40 + '${m.length}'.length * 8.0, 30),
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
              markers: [
                for (final cont in estado.municipales!.contenedores)
                  Marker(point: cont.ubicacion, width: 20, height: 20, child: const MarcadorBasura()),
              ],
              builder: (context, marcadores) => GrupoBasura(marcadores.length),
            ),
          ),
        MarkerLayer(
          markers: [
            for (final p in estado.puntos)
              Marker(
                point: p.ubicacion,
                width: MarcadorPunto.ancho,
                height: MarcadorPunto.alto,
                child: _MarcadorTocable(
                  punto: p,
                  activo: estado.filtro.acepta(p.tipos),
                  seleccionado: identical(p, puntoSeleccionado),
                  animar: animar,
                  alTocar: () => alTocarPunto(p),
                ),
              ),
            if (estado.ubicacion != null)
              Marker(point: estado.ubicacion!, width: 28, height: 28, child: const _PuntoUbicacion()),
          ],
        ),
        SimpleAttributionWidget(
          source: const Text('© OpenStreetMap. Datos: GAMLP – SIT'),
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
            child: MarcadorPunto(punto: punto, seleccionado: seleccionado),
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
