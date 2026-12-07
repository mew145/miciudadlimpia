import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:mi_ciudad_limpia/core/residuos.dart';
import 'package:mi_ciudad_limpia/data/firestore_conversion.dart';
import 'package:mi_ciudad_limpia/data/modelos.dart';

void main() {
  test('puntoDesdeFirestore convierte GeoPoint y Timestamp', () {
    final p = puntoDesdeFirestore('abc', {
      'nombre': 'Acopio Villa Fátima',
      'categoria': 'centro_acopio',
      'ubicacion': const GeoPoint(-16.48, -68.11),
      'tiposResiduo': ['plastico'],
      'fuente': 'usuario',
      'estado': 'pendiente',
      'creadoPor': 'ana',
      'actualizadoEn': Timestamp.fromDate(DateTime.utc(2026, 11, 20)),
    });
    expect(p.id, 'abc');
    expect(p.ubicacion, const LatLng(-16.48, -68.11));
    expect(p.actualizadoEn!.isAtSameMomentAs(DateTime.utc(2026, 11, 20)), isTrue);
    expect(p.estado, EstadoPunto.pendiente);
  });

  test('puntoAFirestore guarda GeoPoint y no duplica lat/lng', () {
    final p = PuntoReciclaje(
      id: 'x',
      nombre: 'Acopio',
      categoria: CategoriaPunto.centroAcopio,
      ubicacion: const LatLng(-16.5, -68.1),
      tipos: {TipoResiduo.vidrio},
      fuente: FuentePunto.usuario,
      estado: EstadoPunto.pendiente,
      creadoPor: 'ana',
    );
    final m = puntoAFirestore(p);
    expect(m['ubicacion'], const GeoPoint(-16.5, -68.1));
    expect(m.containsKey('lat'), isFalse);
    expect(m.containsKey('lng'), isFalse);
    expect(m['tiposResiduo'], ['vidrio']);
    expect(m['creadoPor'], 'ana');
  });

  group('mensajeErrorAuth', () {
    test('traduce los códigos frecuentes', () {
      expect(mensajeErrorAuth('invalid-credential'), 'Correo o contraseña incorrectos.');
      expect(mensajeErrorAuth('email-already-in-use'), contains('Ya existe una cuenta'));
      expect(mensajeErrorAuth('weak-password'), contains('6 caracteres'));
      expect(mensajeErrorAuth('network-request-failed'), contains('Sin conexión'));
      expect(mensajeErrorAuth('requires-recent-login'), contains('vuelve a entrar'));
    });
    test('un código desconocido da un mensaje útil', () {
      expect(mensajeErrorAuth('algo-raro'), 'No se pudo completar. Intenta de nuevo en un momento.');
    });
  });

  test('la caché de Firestore funciona con varias pestañas abiertas (web)', () {
    expect(ajustesFirestore.persistenceEnabled, isTrue);
    expect(ajustesFirestore.webPersistentTabManager, isA<WebPersistentMultipleTabManager>());
  });
}
