import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../core/residuos.dart';
import '../data/consultas.dart';
import '../data/modelos.dart';
import '../data/repositorios.dart';
import 'ajustes.dart';

enum EstadoUbicacion { sinPedir, buscando, lista, denegada, denegadaParaSiempre, servicioApagado, error }

/// Centro de La Paz (Plaza Murillo), usado mientras no hay ubicación.
const centroLaPaz = LatLng(-16.4957, -68.1335);

class MapaEstado extends ChangeNotifier {
  MapaEstado({required this.ajustes, required this.repositorio, required Future<DatosMunicipales> datos}) {
    filtro = ajustes.filtroInicial;
    capaContenedores = ajustes.capaContenedores;
    capaRutas = ajustes.capaRutas;
    datos
        .then((d) {
          municipales = d;
          _rutasVisibles = null;
          notifyListeners();
        })
        .catchError((Object e) {
          errorDatos = 'No se pudieron leer los datos municipales incluidos en la app.';
          notifyListeners();
        });
    _suscripcion = repositorio.puntosAprobados().listen(
      (p) {
        puntos = p;
        cargandoPuntos = false;
        errorPuntos = null;
        notifyListeners();
      },
      onError: (Object e) {
        cargandoPuntos = false;
        errorPuntos = 'Sin conexión. Mostramos los últimos puntos guardados.';
        notifyListeners();
      },
    );
  }

  final Ajustes ajustes;
  final PuntosRepositorio repositorio;
  StreamSubscription<List<PuntoReciclaje>>? _suscripcion;

  DatosMunicipales? municipales;
  String? errorDatos;
  List<PuntoReciclaje> puntos = const [];
  bool cargandoPuntos = true;
  String? errorPuntos;

  late FiltroResiduo filtro;
  late bool capaContenedores;
  late bool capaRutas;

  EstadoUbicacion estadoUbicacion = EstadoUbicacion.sinPedir;
  LatLng? ubicacion;

  /// Ruta resaltada en el mapa (pantalla de rutas cercanas).
  Ruta? rutaActiva;

  /// Filtros de la capa de rutas.
  Set<Turno> turnos = Turno.values.toSet();
  Set<ServicioRuta> servicios = ServicioRuta.values.toSet();
  List<Ruta>? _rutasVisibles;

  /// Rutas que pasan los filtros; se recalcula solo cuando cambian.
  List<Ruta> get rutasVisibles =>
      _rutasVisibles ??= filtrarRutas(municipales?.rutas ?? const [], turnos: turnos, servicios: servicios);

  void alternarTurno(Turno t) {
    turnos = {...turnos}..toggle(t);
    _rutasVisibles = null;
    notifyListeners();
  }

  void alternarServicio(ServicioRuta s) {
    servicios = {...servicios}..toggle(s);
    _rutasVisibles = null;
    notifyListeners();
  }

  LatLng get referencia => ubicacion ?? centroLaPaz;

  List<PuntoCercano> get cercanos =>
      puntosCercanos(puntos, referencia, radioMetros: ajustes.radioCercanos.toDouble(), filtro: filtro);

  List<RutaCercana> rutasCerca({double radio = 200}) =>
      rutasCercanas(municipales?.rutas ?? const [], referencia, radioMetros: radio);

  void elegirFiltro(FiltroResiduo f) {
    filtro = f;
    notifyListeners();
  }

  void alternarContenedores() {
    capaContenedores = !capaContenedores;
    notifyListeners();
  }

  void alternarRutas() {
    capaRutas = !capaRutas;
    notifyListeners();
  }

  void resaltarRuta(Ruta? r) {
    rutaActiva = r;
    notifyListeners();
  }

  /// Pide permiso y obtiene la ubicación. Devuelve la posición o null.
  Future<LatLng?> ubicar() async {
    estadoUbicacion = EstadoUbicacion.buscando;
    notifyListeners();
    try {
      if (!kIsWeb && !await Geolocator.isLocationServiceEnabled()) {
        return _fallo(EstadoUbicacion.servicioApagado);
      }
      var permiso = await Geolocator.checkPermission();
      if (permiso == LocationPermission.denied) {
        permiso = await Geolocator.requestPermission();
      }
      if (permiso == LocationPermission.denied) return _fallo(EstadoUbicacion.denegada);
      if (permiso == LocationPermission.deniedForever) return _fallo(EstadoUbicacion.denegadaParaSiempre);
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 15)),
      );
      ubicacion = LatLng(pos.latitude, pos.longitude);
      estadoUbicacion = EstadoUbicacion.lista;
      notifyListeners();
      return ubicacion;
    } catch (_) {
      return _fallo(EstadoUbicacion.error);
    }
  }

  LatLng? _fallo(EstadoUbicacion e) {
    estadoUbicacion = e;
    notifyListeners();
    return null;
  }

  @override
  void dispose() {
    _suscripcion?.cancel();
    super.dispose();
  }
}

extension _Alternar<T> on Set<T> {
  void toggle(T valor) => contains(valor) ? remove(valor) : add(valor);
}
