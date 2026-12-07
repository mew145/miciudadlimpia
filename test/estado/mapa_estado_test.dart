import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:mi_ciudad_limpia/core/residuos.dart';
import 'package:mi_ciudad_limpia/data/modelos.dart';
import 'package:mi_ciudad_limpia/data/repositorios.dart';
import 'package:mi_ciudad_limpia/estado/ajustes.dart';
import 'package:mi_ciudad_limpia/estado/mapa_estado.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _RepoFijo implements PuntosRepositorio {
  _RepoFijo(this.puntos);
  final List<PuntoReciclaje> puntos;
  @override
  Stream<List<PuntoReciclaje>> puntosAprobados() => Stream.value(puntos);
}

Ruta _ruta(String codigo, Turno turno, double lat) => Ruta(
  codigo: codigo,
  nombre: 'ZONA $codigo',
  servicio: 'RECOLECCION CARGA LATERAL NOCTURNA',
  turno: turno,
  lineas: [
    [LatLng(lat, -68.1345), LatLng(lat, -68.1325)],
  ],
);

Contenedor _basurero(double lat) => Contenedor(ubicacion: LatLng(lat, -68.1335), capacidad: '3,2 m³');

PuntoReciclaje _punto(String id, CategoriaPunto cat) =>
    PuntoReciclaje(id: id, nombre: id, categoria: cat, ubicacion: centroLaPaz, tipos: const {TipoResiduo.plastico});

Future<MapaEstado> _estado() async {
  SharedPreferences.setMockInitialValues({});
  final ajustes = Ajustes(await SharedPreferences.getInstance());
  final estado = MapaEstado(
    ajustes: ajustes,
    repositorio: _RepoFijo([
      _punto('pv', CategoriaPunto.puntoVerde),
      _punto('isla', CategoriaPunto.islaVerde),
      _punto('acopio', CategoriaPunto.centroAcopio),
      _punto('otro', CategoriaPunto.otro),
    ]),
    datos: Future.value(
      DatosMunicipales(
        // Centro: -16.4957. A pasa a ~55 m; B a ~2 km.
        contenedores: [_basurero(-16.4985), _basurero(-16.4960), _basurero(-16.5100), _basurero(-16.4970)],
        rutas: [_ruta('A', Turno.manana, -16.4962), _ruta('B', Turno.noche, -16.5150)],
        zonas: const [],
        fechaDescarga: null,
      ),
    ),
  );
  await Future<void>.delayed(Duration.zero);
  return estado;
}

void main() {
  test('al abrir se ven basureros y solo las rutas que pasan cerca', () async {
    final e = await _estado();
    expect(e.capaBasureros, isTrue);
    expect(e.rutasVisibles.map((r) => r.codigo), ['A']);
  });

  test('apagar rutas cerca las quita del mapa', () async {
    final e = await _estado();
    e.alternarRutasCerca();
    expect(e.capaRutasCerca, isFalse);
    expect(e.rutasVisibles, isEmpty);
  });

  test('basurerosCercanos trae 3 ordenados por distancia', () async {
    final e = await _estado();
    expect(e.basurerosCercanos.map((b) => b.indice), [1, 3, 0]);
  });

  test('rutasPorAqui solo trae las que pasan a 200 m o menos', () async {
    final e = await _estado();
    expect(e.rutasPorAqui.map((r) => r.ruta.codigo), ['A']);
  });

  test('contenedor fuera de rango devuelve null', () async {
    final e = await _estado();
    expect(e.contenedor(-1), isNull);
    expect(e.contenedor(999), isNull);
    expect(e.contenedor(2)?.ubicacion.latitude, -16.5100);
  });

  test('verReciclajeEnMapa enciende la capa y aplica el material', () async {
    final e = await _estado();
    e.alternarReciclaje();
    expect(e.capaReciclaje, isFalse);
    var avisos = 0;
    e.addListener(() => avisos++);
    e.verReciclajeEnMapa(FiltroResiduo.vidrio);
    expect(e.capaReciclaje, isTrue);
    expect(e.filtro, FiltroResiduo.vidrio);
    expect(avisos, 1);
  });

  test('una ruta cercana no se repite al elegir su turno', () async {
    final e = await _estado();
    e.alternarTurno(Turno.manana);
    expect(e.rutasVisibles.map((r) => r.codigo), ['A']);
  });

  test('al elegir un turno aparecen sus rutas', () async {
    final e = await _estado();
    e.alternarRutasCerca();
    e.alternarTurno(Turno.noche);
    expect(e.rutasVisibles.map((r) => r.codigo), ['B']);
  });

  test('una ruta fijada se ve aunque su turno no esté elegido', () async {
    final e = await _estado();
    e.alternarRutasCerca();
    final a = e.municipales!.rutas.first;
    e.alternarRutaFijada(a);
    expect(e.rutasVisibles, [a]);
    expect(e.estaFijada(a), isTrue);
    e.alternarRutaFijada(a);
    expect(e.rutasVisibles, isEmpty);
  });

  test('ocultar un tipo de punto lo quita del mapa y de cercanos', () async {
    final e = await _estado();
    expect(e.puntosVisibles, hasLength(4));
    e.alternarCategoria(CategoriaPunto.islaVerde);
    expect(e.puntosVisibles.map((p) => p.id), isNot(contains('isla')));
    expect(e.cercanos.map((c) => c.punto.id), isNot(contains('isla')));
  });

  test('"Centros de acopio y otros" incluye la categoría otro', () async {
    final e = await _estado();
    e.alternarCategoria(CategoriaPunto.centroAcopio);
    expect(e.puntosVisibles.map((p) => p.id), ['pv', 'isla']);
  });

  test('cada ruta con nombre tiene su propio color; las demás no', () async {
    final e = await _estado();
    final a = e.municipales!.rutas[0], b = e.municipales!.rutas[1];
    expect(e.colorRuta(a), isNotNull);
    expect(e.colorRuta(a), isNot(e.colorRuta(b)));
    expect(e.colorRuta(Ruta(servicio: 'x', turno: Turno.noche, lineas: const [])), isNull);
  });

  test('mostrar todas y ninguna de las rutas por zona', () async {
    final e = await _estado();
    e.alternarRutasCerca();
    e.fijarTodasConNombre();
    expect(e.rutasFijadas, hasLength(2));
    e.ocultarRutas();
    expect(e.rutasVisibles, isEmpty);
  });

  group('lugar elegido', () {
    const sopocachi = LatLng(-16.5100, -68.1335);

    test('sin ubicación ni lugar, todo es cerca del centro', () async {
      final e = await _estado();
      expect(e.referencia, centroLaPaz);
      expect(e.tituloCerca, 'Cerca del centro');
    });

    test('elegir un lugar mueve lo cercano a ese lugar', () async {
      final e = await _estado();
      e.elegirLugar(sopocachi, nombre: 'Sopocachi');
      expect(e.referencia, sopocachi);
      expect(e.tituloCerca, 'Cerca de Sopocachi');
      expect(e.basurerosCercanos.first.indice, 2, reason: 'el basurero en -16.5100');
      expect(e.rutasPorAqui.map((r) => r.ruta.codigo), isEmpty);
    });

    test('el lugar elegido manda aunque haya ubicación', () async {
      final e = await _estado();
      e.ubicacion = const LatLng(-16.4960, -68.1335);
      e.elegirLugar(sopocachi);
      expect(e.referencia, sopocachi);
      expect(e.tituloCerca, 'Cerca de esta zona');
    });

    test('olvidar el lugar vuelve a la ubicación', () async {
      final e = await _estado();
      e.ubicacion = const LatLng(-16.4960, -68.1335);
      e.elegirLugar(sopocachi, nombre: 'Sopocachi');
      e.olvidarLugar();
      expect(e.referencia, e.ubicacion);
      expect(e.tituloCerca, 'Cerca de ti');
    });

    test('ofrece buscar aquí solo si el mapa se alejó más de 300 m', () async {
      final e = await _estado();
      expect(e.lejosDeReferencia(const LatLng(-16.4970, -68.1335)), isFalse); // ~140 m
      expect(e.lejosDeReferencia(const LatLng(-16.5000, -68.1335)), isTrue); // ~480 m
    });
  });
}
