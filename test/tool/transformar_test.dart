import 'package:flutter_test/flutter_test.dart';

import '../../tool/gamlp/transformar.dart';

void main() {
  group('categoriaContenedor', () {
    test('reconoce islas verdes y diferenciados', () {
      expect(categoriaContenedor('islas verdes 20m3'), 'isla_verde');
      expect(categoriaContenedor('contenedores diferenciados 3_2m3'), 'diferenciado');
      expect(categoriaContenedor('contenedores domiciliarios 3_2m3'), 'comun');
      expect(categoriaContenedor(null), 'comun');
    });
  });

  group('capacidadContenedor', () {
    test('convierte el texto de la capa a metros cúbicos legibles', () {
      expect(capacidadContenedor('contenedores domiciliarios 3_2m3'), '3,2 m³');
      expect(capacidadContenedor('islas verdes 20m3'), '20 m³');
      expect(capacidadContenedor('contenedores 2.2 m3'), '2,2 m³');
      expect(capacidadContenedor('sin dato'), isNull);
    });
  });

  test('normalizarTurno', () {
    expect(normalizarTurno('MAÑANA'), 'manana');
    expect(normalizarTurno('TARDE'), 'tarde');
    expect(normalizarTurno('NOCHE'), 'noche');
    expect(normalizarTurno(null), 'sin_dato');
  });

  test('distanciaMetros entre Plaza Murillo y Plaza Abaroa es ~1,7 km', () {
    final d = distanciaMetros(-16.49568, -68.13353, -16.50974, -68.12636);
    expect(d, closeTo(1735, 60));
  });

  test('centroide de un cuadrado es su centro', () {
    final c = centroide([
      [0, 0],
      [2, 0],
      [2, 2],
      [0, 2],
      [0, 0],
    ]);
    expect(c.lat, closeTo(1, 1e-9));
    expect(c.lng, closeTo(1, 1e-9));
  });

  group('simplificar', () {
    test('quita puntos casi alineados y conserva los extremos', () {
      final linea = [
        [0.0, 0.0],
        [0.0, 0.0001],
        [0.000001, 0.0002],
        [0.0, 0.0003],
      ];
      expect(simplificar(linea, 0.00004), [
        [0.0, 0.0],
        [0.0, 0.0003],
      ]);
    });

    test('conserva una esquina real', () {
      final linea = [
        [0.0, 0.0],
        [0.0, 0.001],
        [0.001, 0.001],
      ];
      expect(simplificar(linea, 0.00004), linea);
    });
  });

  test('agruparRutas sin código agrupa por servicio y turno', () {
    Map<String, dynamic> tramo(String servicio, String turno) => <String, dynamic>{
      'properties': {'descripcio': servicio, 'turno': turno, 'empresa': 'La Paz Limpia (LPL)'},
      'geometry': {
        'type': 'MultiLineString',
        'coordinates': [
          [
            [-68.1, -16.5, 0],
            [-68.2, -16.6, 0],
          ],
        ],
      },
    };
    final rutas = agruparRutas([
      tramo('RECOLECCION CARGA TRASERA LADERA OESTE', 'MAÑANA'),
      tramo('RECOLECCION CARGA TRASERA LADERA OESTE', 'MAÑANA'),
      tramo('RECOLECCION CARGA LATERAL NOCTURNA', 'NOCHE'),
    ]);
    expect(rutas, hasLength(2));
    expect(rutas.every((r) => r['codigo'] == null && r['nombre'] == null), isTrue);
  });

  test('agruparRutas une tramos con el mismo código y guarda [lat, lng]', () {
    Map<String, dynamic> tramo(String codigo, List<List<num>> coords) => <String, dynamic>{
      'properties': {
        'codi': codigo,
        'ruta': 'SOPOCACHI BAJO -  SAN JORGE',
        'descripcio': 'RECOLECCION CARGA LATERAL NOCTURNA',
        'turno': 'NOCHE',
        'empresa': 'LA PAZ LIMIPIA S.A.',
      },
      'geometry': {
        'type': 'MultiLineString',
        'coordinates': [coords],
      },
    };
    final rutas = agruparRutas([
      tramo('RLD-13-06', [
        [-68.1, -16.5, 0],
        [-68.2, -16.6, 0],
      ]),
      tramo('RLD-13-06', [
        [-68.3, -16.7, 0],
        [-68.4, -16.8, 0],
      ]),
      tramo('RTD-21-06', [
        [-68.0, -16.5, 0],
        [-68.01, -16.51, 0],
      ]),
    ]);
    expect(rutas, hasLength(2));
    final noche = rutas.firstWhere((r) => r['codigo'] == 'RLD-13-06');
    expect(noche['turno'], 'noche');
    expect(noche['nombre'], 'SOPOCACHI BAJO - SAN JORGE');
    expect(noche['lineas'], hasLength(2));
    expect((noche['lineas'] as List).first.first, [-16.5, -68.1]);
  });
}
