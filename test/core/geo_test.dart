import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:mi_ciudad_limpia/core/geo.dart';

void main() {
  const plazaMurillo = LatLng(-16.49568, -68.13353);
  const plazaAbaroa = LatLng(-16.50974, -68.12636);

  test('distanciaMetros entre Plaza Murillo y Plaza Abaroa', () {
    expect(distanciaMetros(plazaMurillo, plazaAbaroa), closeTo(1735, 60));
    expect(distanciaMetros(plazaMurillo, plazaMurillo), 0);
  });

  group('distanciaALineaMetros', () {
    // Línea este-oeste sobre la latitud -16.5.
    const linea = [LatLng(-16.5, -68.14), LatLng(-16.5, -68.12)];

    test('punto encima de la línea está a 0 m', () {
      expect(distanciaALineaMetros(const LatLng(-16.5, -68.13), linea), closeTo(0, 0.5));
    });

    test('punto 0,001° al norte está a ~111 m', () {
      expect(distanciaALineaMetros(const LatLng(-16.499, -68.13), linea), closeTo(111, 2));
    });

    test('punto más allá del extremo mide hasta el extremo', () {
      final d = distanciaALineaMetros(const LatLng(-16.5, -68.11), linea);
      expect(d, closeTo(distanciaMetros(const LatLng(-16.5, -68.11), linea.last), 2));
    });

    test('línea de un solo punto mide hasta ese punto', () {
      expect(distanciaALineaMetros(plazaMurillo, const [plazaAbaroa]), closeTo(1735, 60));
    });
  });

  group('formatoDistancia', () {
    test('metros redondeados a 10 bajo 1 km', () {
      expect(formatoDistancia(0), '0 m');
      expect(formatoDistancia(447), '450 m');
      expect(formatoDistancia(994), '990 m');
    });
    test('kilómetros con una decimal desde 1 km', () {
      expect(formatoDistancia(1000), '1 km');
      expect(formatoDistancia(1735), '1,7 km');
      expect(formatoDistancia(12400), '12 km');
    });
  });
}
