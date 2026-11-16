import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:mi_ciudad_limpia/core/residuos.dart';
import 'package:mi_ciudad_limpia/data/modelos.dart';

void main() {
  group('PuntoReciclaje.desdeMapa', () {
    test('lee el formato de assets (lat/lng sueltos)', () {
      final p = PuntoReciclaje.desdeMapa('pv', {
        'nombre': 'Punto Verde Central',
        'categoria': 'punto_verde',
        'direccion': 'Av. Del Poeta',
        'lat': -16.50468,
        'lng': -68.12601,
        'tiposResiduo': ['plastico', 'carton', 'electronico'],
        'horario': [
          {
            'dias': [1, 2, 3, 4, 5],
            'abre': '08:00',
            'cierra': '12:00',
          },
        ],
        'materialesVerificados': true,
      });
      expect(p.categoria, CategoriaPunto.puntoVerde);
      expect(p.ubicacion, const LatLng(-16.50468, -68.12601));
      expect(p.tipos, {TipoResiduo.plastico, TipoResiduo.carton, TipoResiduo.electronico});
      expect(p.horario.single.cierra, '12:00');
      expect(p.estado, EstadoPunto.aprobado);
      expect(p.fuente, FuentePunto.gamlp);
    });

    test('valores ausentes toman valores seguros', () {
      final p = PuntoReciclaje.desdeMapa('x', {'lat': -16.5, 'lng': -68.1, 'fuente': 'usuario', 'estado': 'pendiente'});
      expect(p.nombre, 'Punto de reciclaje');
      expect(p.categoria, CategoriaPunto.otro);
      expect(p.tipos, isEmpty);
      expect(p.horario, isEmpty);
      expect(p.estado, EstadoPunto.pendiente);
      expect(p.fuente, FuentePunto.usuario);
    });

    test('aMapa y desdeMapa son inversas', () {
      final p = PuntoReciclaje.desdeMapa('a', {
        'nombre': 'Isla verde Plaza Sucre',
        'categoria': 'isla_verde',
        'lat': -16.5,
        'lng': -68.1,
        'tiposResiduo': ['vidrio'],
        'fuente': 'gamlp',
        'estado': 'aprobado',
      });
      final otra = PuntoReciclaje.desdeMapa('a', p.aMapa());
      expect(otra.nombre, p.nombre);
      expect(otra.categoria, p.categoria);
      expect(otra.tipos, p.tipos);
      expect(otra.ubicacion, p.ubicacion);
    });
  });

  group('Ruta', () {
    test('título legible con nombre de ruta', () {
      final r = Ruta.desdeMapa({
        'codigo': 'RLD-13-06',
        'nombre': 'SOPOCACHI BAJO - SAN JORGE - CENTRO',
        'servicio': 'RECOLECCION CARGA LATERAL NOCTURNA',
        'turno': 'noche',
        'empresa': 'LA PAZ LIMIPIA S.A.',
        'lineas': [
          [
            [-16.5, -68.1],
            [-16.51, -68.11],
          ],
        ],
      });
      expect(r.titulo, 'Sopocachi Bajo, San Jorge y Centro');
      expect(r.servicioLegible, 'Recolección con carga lateral, nocturna');
      expect(r.turno, Turno.noche);
      expect(r.lineas.single.first, const LatLng(-16.5, -68.1));
    });

    test('sin nombre usa el servicio como título', () {
      final r = Ruta.desdeMapa({
        'codigo': null,
        'nombre': null,
        'servicio': 'RECOLECCION CARGA TRASERA LADERA OESTE',
        'turno': 'manana',
        'empresa': 'La Paz Limpia (LPL)',
        'lineas': [],
      });
      expect(r.titulo, 'Recolección con carga trasera, Ladera Oeste');
    });
  });

  test('normalizarBusqueda quita tildes y mayúsculas', () {
    expect(normalizarBusqueda('  Plaza ESPAÑA  '), 'plaza espana');
    expect(normalizarBusqueda('Miraflores Sur'), 'miraflores sur');
  });

  test('nombres cortados en la fuente terminan en "y otras zonas"', () {
    Ruta r(String n) => Ruta(nombre: n, servicio: '', turno: Turno.noche, lineas: const []);
    expect(r('BARRIO GRAFICO - VILLA EL CARMEN - LA MER...').titulo, 'Barrio Grafico, Villa El Carmen y otras zonas');
    expect(r('SOPOCACHI ALTO - TEMBLADERANI - OBRAJES..........').titulo, 'Sopocachi Alto, Tembladerani y otras zonas');
    expect(r('PAMPAHASI ALTO Y BAJO - VILLA SALOMé').titulo, 'Pampahasi Alto y Bajo y Villa Salomé');
  });
}
