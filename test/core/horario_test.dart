import 'package:flutter_test/flutter_test.dart';
import 'package:mi_ciudad_limpia/core/horario.dart';

void main() {
  // Punto Verde Central: lunes a viernes 8:00–12:00 y 14:30–18:30.
  const franjas = [
    FranjaHorario(dias: [1, 2, 3, 4, 5], abre: '08:00', cierra: '12:00'),
    FranjaHorario(dias: [1, 2, 3, 4, 5], abre: '14:30', cierra: '18:30'),
  ];
  // 16 de noviembre de 2026 es lunes.
  DateTime lunes(int h, int m) => DateTime(2026, 11, 16, h, m);

  test('sin franjas está disponible siempre', () {
    final e = estadoApertura(const [], lunes(3, 0));
    expect(e.tipo, TipoApertura.siempre);
    expect(textoEstado(e), 'Disponible todo el día');
  });

  test('dentro de una franja está abierto y dice a qué hora cierra', () {
    final e = estadoApertura(franjas, lunes(10, 15));
    expect(e.tipo, TipoApertura.abierto);
    expect(textoEstado(e), 'Abierto, cierra a las 12:00');
  });

  test('entre franjas está cerrado y dice cuándo abre hoy', () {
    final e = estadoApertura(franjas, lunes(13, 0));
    expect(e.tipo, TipoApertura.cerrado);
    expect(textoEstado(e), 'Cerrado, abre a las 14:30');
  });

  test('la hora de cierre ya cuenta como cerrado', () {
    expect(estadoApertura(franjas, lunes(12, 0)).tipo, TipoApertura.cerrado);
  });

  test('viernes en la noche abre el lunes', () {
    final viernes = DateTime(2026, 11, 20, 20, 0);
    expect(textoEstado(estadoApertura(franjas, viernes)), 'Cerrado, abre el lunes a las 8:00');
  });

  test('antes de abrir mañana dice "mañana"', () {
    final e = estadoApertura(franjas, lunes(19, 0));
    expect(textoEstado(e), 'Cerrado, abre mañana a las 8:00');
  });

  test('formato de 12 horas', () {
    final e = estadoApertura(franjas, lunes(13, 0));
    expect(textoEstado(e, hora24: false), 'Cerrado, abre a las 2:30 p. m.');
  });

  test('resumen agrupa días iguales', () {
    expect(resumenHorario(franjas), ['Lunes a viernes: 8:00 a 12:00 y 14:30 a 18:30', 'Sábado y domingo: cerrado']);
  });

  group('errorFranjas', () {
    test('dos tramos el mismo día sin cruzarse son válidos', () {
      expect(errorFranjas(franjas), isNull);
    });

    test('un tramo sin días es inválido', () {
      expect(errorFranjas(const [FranjaHorario(dias: [], abre: '08:00', cierra: '12:00')]), contains('días'));
    });

    test('cierre igual o anterior a la apertura es inválido', () {
      expect(
        errorFranjas(const [
          FranjaHorario(dias: [1], abre: '12:00', cierra: '12:00'),
        ]),
        contains('cierre'),
      );
    });

    test('tramos que se cruzan el mismo día son inválidos', () {
      expect(
        errorFranjas(const [
          FranjaHorario(dias: [1, 2], abre: '08:00', cierra: '13:00'),
          FranjaHorario(dias: [2, 3], abre: '12:00', cierra: '18:00'),
        ]),
        contains('cruzan'),
      );
    });

    test('tramos que se cruzan en días distintos son válidos', () {
      expect(
        errorFranjas(const [
          FranjaHorario(dias: [1], abre: '08:00', cierra: '13:00'),
          FranjaHorario(dias: [6], abre: '12:00', cierra: '18:00'),
        ]),
        isNull,
      );
    });
  });
}
