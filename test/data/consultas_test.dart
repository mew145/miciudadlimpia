import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:mi_ciudad_limpia/core/residuos.dart';
import 'package:mi_ciudad_limpia/data/consultas.dart';
import 'package:mi_ciudad_limpia/data/modelos.dart';

PuntoReciclaje punto(String id, double lat, double lng, Set<TipoResiduo> tipos, {String? nombre}) => PuntoReciclaje(
  id: id,
  nombre: nombre ?? id,
  categoria: CategoriaPunto.islaVerde,
  ubicacion: LatLng(lat, lng),
  tipos: tipos,
);

void main() {
  const origen = LatLng(-16.5, -68.13);

  group('puntosCercanos', () {
    final puntos = [
      punto('lejos', -16.52, -68.13, {TipoResiduo.plastico}), // ~2,2 km
      punto('cerca', -16.501, -68.13, {TipoResiduo.vidrio}), // ~110 m
      punto('medio', -16.505, -68.13, {TipoResiduo.plastico}), // ~550 m
    ];

    test('ordena por distancia y respeta el radio', () {
      final r = puntosCercanos(puntos, origen, radioMetros: 1000, filtro: FiltroResiduo.todo);
      expect(r.map((c) => c.punto.id), ['cerca', 'medio']);
      expect(r.first.distancia, closeTo(111, 3));
    });

    test('aplica el filtro de residuo', () {
      final r = puntosCercanos(puntos, origen, radioMetros: 5000, filtro: FiltroResiduo.plastico);
      expect(r.map((c) => c.punto.id), ['medio', 'lejos']);
    });
  });

  group('rutasCercanas', () {
    Ruta ruta(String? codigo, double lat) => Ruta(
      codigo: codigo,
      servicio: 'RECOLECCION CARGA LATERAL NOCTURNA',
      turno: Turno.noche,
      lineas: [
        [LatLng(lat, -68.14), LatLng(lat, -68.12)],
      ],
    );

    test('devuelve las rutas dentro del radio, la más cercana primero', () {
      final r = rutasCercanas([ruta('A', -16.5015), ruta('B', -16.5005), ruta('C', -16.52)], origen, radioMetros: 200);
      expect(r.map((c) => c.ruta.codigo), ['B', 'A']);
      expect(r.first.distancia, closeTo(55, 3));
    });
  });

  group('buscar', () {
    final zonas = [
      const Zona(nombre: 'Sopocachi', macrodistrito: 'COTAHUMA', ubicacion: LatLng(-16.51, -68.13)),
      const Zona(nombre: 'San Jorge', macrodistrito: 'COTAHUMA', ubicacion: LatLng(-16.52, -68.12)),
    ];
    final puntos = [punto('p1', -16.5, -68.1, {}, nombre: 'Isla verde Plaza España')];

    test('encuentra zonas y puntos sin importar tildes', () {
      expect(buscar('espana', zonas, puntos).map((r) => r.titulo), ['Isla verde Plaza España']);
      expect(buscar('sopo', zonas, puntos).map((r) => r.titulo), ['Sopocachi']);
    });

    test('texto vacío o de una letra no devuelve nada', () {
      expect(buscar(' ', zonas, puntos), isEmpty);
      expect(buscar('s', zonas, puntos), isEmpty);
    });

    test('los que empiezan con el texto van primero', () {
      expect(buscar('san', zonas, [punto('x', 0, 0, {}, nombre: 'Isla verde Plaza San Pedro')]).map((r) => r.titulo), [
        'San Jorge',
        'Isla verde Plaza San Pedro',
      ]);
    });
  });

  group('filtrarRutas', () {
    Ruta r(String servicio, Turno turno) => Ruta(servicio: servicio, turno: turno, lineas: const []);
    final rutas = [
      r('RECOLECCION CARGA LATERAL NOCTURNA', Turno.noche),
      r('RECOLECCION DOMICILIARIA CARGA TRASERA DIURNA', Turno.manana),
      r('RECOLECCION CARGA LATERAL TARDE', Turno.tarde),
    ];

    test('por turno', () {
      final v = filtrarRutas(rutas, turnos: {Turno.noche}, servicios: ServicioRuta.values.toSet());
      expect(v.map((x) => x.turno), [Turno.noche]);
    });

    test('por servicio: vaciado de contenedores o recojo puerta a puerta', () {
      expect(rutas[0].tipoServicio, ServicioRuta.contenedores);
      expect(rutas[1].tipoServicio, ServicioRuta.puertaAPuerta);
      final v = filtrarRutas(rutas, turnos: Turno.values.toSet(), servicios: {ServicioRuta.puertaAPuerta});
      expect(v, hasLength(1));
    });
  });

  group('combinarPuntos', () {
    test('agrega los puntos locales que aún no están en la nube', () {
      final nube = [punto('pv', 0, 0, {}, nombre: 'Punto Verde editado'), punto('usuario1', 0, 0, {})];
      final locales = [punto('pv', 0, 0, {}, nombre: 'Punto Verde'), punto('isla1', 0, 0, {})];
      final r = combinarPuntos(nube, locales);
      expect(r.map((p) => p.id), ['pv', 'usuario1', 'isla1']);
      expect(r.first.nombre, 'Punto Verde editado');
    });
  });

  group('contenedoresCercanos', () {
    Contenedor c(double lat) => Contenedor(ubicacion: LatLng(lat, -68.13));

    test('devuelve los más cercanos en orden y con su índice', () {
      final r = contenedoresCercanos([c(-16.5027), c(-16.5009), c(-16.5018)], origen); // ~300, ~100, ~200 m
      expect(r.map((x) => x.indice), [1, 2, 0]);
      expect(r[0].distancia, lessThan(r[1].distancia));
      expect(r[1].distancia, lessThan(r[2].distancia));
      expect(r[0].distancia, closeTo(100, 5));
    });

    test('respeta el límite', () {
      final r = contenedoresCercanos([for (var i = 1; i <= 5; i++) c(-16.5 - i / 1000)], origen, limite: 2);
      expect(r, hasLength(2));
    });

    test('lista vacía devuelve vacío', () {
      expect(contenedoresCercanos(const [], origen), isEmpty);
    });
  });

  group('zonaMasCercana', () {
    final zonas = [
      const Zona(nombre: 'Sopocachi', ubicacion: LatLng(-16.51, -68.13)),
      const Zona(nombre: 'Miraflores', ubicacion: LatLng(-16.49, -68.12)),
    ];

    test('devuelve la zona de centro más próximo', () {
      expect(zonaMasCercana(zonas, const LatLng(-16.508, -68.131))?.nombre, 'Sopocachi');
      expect(zonaMasCercana(zonas, const LatLng(-16.491, -68.121))?.nombre, 'Miraflores');
    });

    test('sin zonas devuelve null', () {
      expect(zonaMasCercana(const [], origen), isNull);
    });
  });
}
