import 'package:flutter_test/flutter_test.dart';
import 'package:mi_ciudad_limpia/core/objetos.dart';
import 'package:mi_ciudad_limpia/core/residuos.dart';

void main() {
  test('encuentra objetos sin importar tildes ni mayúsculas', () {
    final r = buscarObjeto('BOTELLA de plastico');
    expect(r.first.nombre, 'Botella de plástico');
    expect(r.first.destino, DestinoObjeto.reciclable);
    expect(r.first.residuo, TipoResiduo.plastico);
  });

  test('busca también por sinónimos', () {
    expect(buscarObjeto('nylon').map((o) => o.nombre), contains('Bolsa plástica'));
    expect(buscarObjeto('celular').first.residuo, TipoResiduo.electronico);
  });

  test('los objetos que no se reciclan lo dicen', () {
    final r = buscarObjeto('servilleta').first;
    expect(r.destino, DestinoObjeto.basuraComun);
    expect(r.residuo, isNull);
  });

  test('menos de 2 letras no busca', () {
    expect(buscarObjeto('b'), isEmpty);
  });

  test('todo objeto reciclable indica su residuo', () {
    for (final o in catalogoObjetos.where((o) => o.destino == DestinoObjeto.reciclable)) {
      expect(o.residuo, isNotNull, reason: o.nombre);
    }
  });
}
