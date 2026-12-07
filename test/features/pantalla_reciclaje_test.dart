import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:mi_ciudad_limpia/core/residuos.dart';
import 'package:mi_ciudad_limpia/data/modelos.dart';
import 'package:mi_ciudad_limpia/features/reciclaje/pantalla_reciclaje.dart';

import 'utiles.dart';

final _papelera = PuntoReciclaje(
  id: 'papelera',
  nombre: 'Centro de acopio La Papelera',
  categoria: CategoriaPunto.centroAcopio,
  ubicacion: const LatLng(-16.4967, -68.1335),
  tipos: const {TipoResiduo.papel, TipoResiduo.carton},
);

void main() {
  testWidgets('Reciclaje abre en Dónde reciclar y cambia a Qué reciclar', (tester) async {
    await montar(tester, const PantallaReciclaje(), puntos: [islaDePrueba]);
    expect(find.text('Isla verde Plaza Sucre'), findsOneWidget);
    await tester.tap(find.text('Qué reciclar'));
    await tester.pumpAndSettle();
    expect(find.text('¿Dónde va esto?'), findsOneWidget);
    expect(find.text('Isla verde Plaza Sucre'), findsNothing);
  });

  testWidgets('elegir un material filtra la lista', (tester) async {
    await montar(tester, const PantallaReciclaje(), puntos: [islaDePrueba, _papelera]);
    expect(find.text('Isla verde Plaza Sucre'), findsOneWidget);
    expect(find.text('Centro de acopio La Papelera'), findsOneWidget);
    await tester.ensureVisible(find.text('Papel y cartón'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Papel y cartón'));
    await tester.pumpAndSettle();
    expect(find.text('Isla verde Plaza Sucre'), findsNothing);
    expect(find.text('Centro de acopio La Papelera'), findsOneWidget);
  });
}
