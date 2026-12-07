import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mi_ciudad_limpia/data/repositorios.dart';
import 'package:mi_ciudad_limpia/features/basurero/pantalla_basurero.dart';

import 'utiles.dart';

void main() {
  testWidgets('muestra capacidad, zona y aviso de no reciclar', (tester) async {
    await montar(tester, const PantallaBasurero(idBasurero: '0', conMapa: false));
    expect(find.textContaining('3,2 m³'), findsWidgets);
    expect(find.textContaining('Sopocachi'), findsWidgets);
    expect(find.textContaining('No es para reciclar'), findsOneWidget);
    expect(find.text('Cómo llegar'), findsOneWidget);
    expect(find.text('Reportar lleno o dañado'), findsOneWidget);
  });

  testWidgets('muestra las rutas que pasan cerca con su turno', (tester) async {
    await montar(tester, const PantallaBasurero(idBasurero: '0', conMapa: false));
    expect(find.text('Sopocachi Bajo y San Jorge'), findsOneWidget);
    expect(find.textContaining('Turno noche'), findsOneWidget);
  });

  for (final id in ['abc', '999']) {
    testWidgets('id inválido "$id" muestra que no existe', (tester) async {
      await montar(tester, PantallaBasurero(idBasurero: id, conMapa: false));
      expect(find.text('Este basurero no existe.'), findsOneWidget);
    });
  }

  testWidgets('sin datos todavía muestra cargando', (tester) async {
    await montar(
      tester,
      const PantallaBasurero(idBasurero: '0', conMapa: false),
      datos: Completer<DatosMunicipales>().future,
    );
    expect(find.text('Cargando…'), findsOneWidget);
  });
}
