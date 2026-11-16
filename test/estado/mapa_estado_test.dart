import 'package:flutter_test/flutter_test.dart';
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

Ruta _ruta(String codigo, Turno turno) => Ruta(
  codigo: codigo,
  nombre: 'ZONA $codigo',
  servicio: 'RECOLECCION CARGA LATERAL NOCTURNA',
  turno: turno,
  lineas: const [],
);

PuntoReciclaje _punto(String id, CategoriaPunto cat) => PuntoReciclaje(
  id: id,
  nombre: id,
  categoria: cat,
  ubicacion: centroLaPaz,
  tipos: const {TipoResiduo.plastico},
);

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
        contenedores: const [],
        rutas: [_ruta('A', Turno.manana), _ruta('B', Turno.noche)],
        zonas: const [],
        fechaDescarga: null,
      ),
    ),
  );
  await Future<void>.delayed(Duration.zero);
  return estado;
}

void main() {
  test('el mapa abre sin rutas ni basureros', () async {
    final e = await _estado();
    expect(e.rutasVisibles, isEmpty);
    expect(e.capaContenedores, isFalse);
  });

  test('al elegir un turno aparecen sus rutas', () async {
    final e = await _estado();
    e.alternarTurno(Turno.noche);
    expect(e.rutasVisibles.map((r) => r.codigo), ['B']);
  });

  test('una ruta fijada se ve aunque su turno no esté elegido', () async {
    final e = await _estado();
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
    e.fijarTodasConNombre();
    expect(e.rutasFijadas, hasLength(2));
    e.ocultarRutas();
    expect(e.rutasVisibles, isEmpty);
  });
}
