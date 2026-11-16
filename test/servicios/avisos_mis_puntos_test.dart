import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:mi_ciudad_limpia/data/modelos.dart';
import 'package:mi_ciudad_limpia/servicios/avisos_mis_puntos.dart';

PuntoReciclaje p(String id, EstadoPunto estado, {String? motivo}) => PuntoReciclaje(
  id: id,
  nombre: 'Punto $id',
  categoria: CategoriaPunto.centroAcopio,
  ubicacion: const LatLng(0, 0),
  tipos: const {},
  estado: estado,
  motivoRechazo: motivo,
);

void main() {
  test('avisa cuando un punto pendiente se aprueba o se rechaza', () {
    final mensajes = mensajesDeCambio(
      {'a': 'pendiente', 'b': 'pendiente', 'c': 'aprobado'},
      [
        p('a', EstadoPunto.aprobado),
        p('b', EstadoPunto.rechazado, motivo: 'Dirección incompleta'),
        p('c', EstadoPunto.aprobado),
      ],
    );
    expect(mensajes, [
      'Tu punto "Punto a" fue aprobado y ya aparece en el mapa.',
      'Tu punto "Punto b" no fue aprobado: Dirección incompleta',
    ]);
  });

  test('la primera vez (sin estados guardados) no avisa nada', () {
    expect(mensajesDeCambio({}, [p('a', EstadoPunto.aprobado)]), isEmpty);
  });

  test('un punto nuevo pendiente no genera aviso', () {
    expect(mensajesDeCambio({'a': 'aprobado'}, [p('a', EstadoPunto.aprobado), p('n', EstadoPunto.pendiente)]), isEmpty);
  });
}
