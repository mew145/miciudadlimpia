import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:mi_ciudad_limpia/data/modelos.dart';
import 'package:mi_ciudad_limpia/data/repositorios.dart';
import 'package:mi_ciudad_limpia/estado/mapa_estado.dart';
import 'package:mi_ciudad_limpia/features/mapa/panel_aqui_cerca.dart';
import 'package:provider/provider.dart';

import 'utiles.dart';

Widget _panel({VoidCallback? alPedirUbicacion}) => Scaffold(
  body: PanelAquiCerca(
    scroll: ScrollController(),
    alElegirPunto: (_) {},
    alElegirBasurero: (_) {},
    alPedirUbicacion: alPedirUbicacion ?? () {},
  ),
);

MapaEstado _estadoDe(WidgetTester tester) => tester.element(find.byType(PanelAquiCerca)).read<MapaEstado>();

void main() {
  testWidgets('el basurero más cercano va primero', (tester) async {
    await montar(tester, _panel(), puntos: [islaDePrueba]);
    final basurero = tester.getTopLeft(find.text('Basurero más cercano')).dy;
    final carro = tester.getTopLeft(find.text('El carro pasa por aquí')).dy;
    final reciclar = tester.getTopLeft(find.text('Para reciclar')).dy;
    expect(basurero, lessThan(carro));
    expect(carro, lessThan(reciclar));
    expect(find.textContaining('3,2 m³'), findsWidgets);
    expect(find.text('Sopocachi Bajo y San Jorge'), findsOneWidget);
    expect(find.text('Isla verde Plaza Sucre'), findsOneWidget);
  });

  testWidgets('sin ubicación dice "del centro"', (tester) async {
    await montar(tester, _panel());
    expect(find.text('Cerca del centro'), findsOneWidget);
    expect(find.textContaining('de ti'), findsNothing);
  });

  testWidgets('sin rutas cerca ofrece ver recolección', (tester) async {
    final lejos = DatosMunicipales(
      contenedores: datosDePrueba.contenedores,
      rutas: [
        Ruta(
          servicio: 'RECOLECCION CARGA LATERAL NOCTURNA',
          turno: Turno.noche,
          lineas: const [
            [LatLng(-16.52, -68.14), LatLng(-16.52, -68.13)],
          ],
        ),
      ],
      zonas: const [],
      fechaDescarga: null,
    );
    await montar(tester, _panel(), datos: Future.value(lejos));
    expect(find.text('Ningún recorrido registrado pasa a menos de 200 m.'), findsOneWidget);
    expect(find.text('Ver recolección'), findsOneWidget);
  });

  testWidgets('datos cargando no falla', (tester) async {
    await montar(tester, _panel(), datos: Completer<DatosMunicipales>().future);
    expect(find.text('Cargando…'), findsOneWidget);
  });

  testWidgets('no repite la categoría cuando ya es el nombre', (tester) async {
    final diferenciado = PuntoReciclaje(
      id: 'dif',
      nombre: 'Contenedor diferenciado',
      categoria: CategoriaPunto.contenedorDiferenciado,
      ubicacion: islaDePrueba.ubicacion,
      tipos: islaDePrueba.tipos,
      zona: 'Casco Urbano Central',
    );
    await montar(tester, _panel(), puntos: [diferenciado]);
    expect(find.text('Contenedor diferenciado'), findsOneWidget);
    expect(find.text('Casco Urbano Central'), findsOneWidget);
  });

  testWidgets('sin ubicación invita a activarla', (tester) async {
    var pedida = 0;
    await montar(tester, _panel(alPedirUbicacion: () => pedida++));
    expect(find.text('Activa tu ubicación para ver el basurero más cercano a ti.'), findsOneWidget);
    await tester.tap(find.text('Usar mi ubicación'));
    expect(pedida, 1);
  });

  testWidgets('con ubicación no muestra la invitación', (tester) async {
    await montar(tester, _panel());
    // elegir y olvidar un lugar avisa a la pantalla del cambio de ubicación.
    _estadoDe(tester)
      ..ubicacion = centroLaPaz
      ..elegirLugar(centroLaPaz)
      ..olvidarLugar();
    await tester.pumpAndSettle();
    expect(find.text('Usar mi ubicación'), findsNothing);
    expect(find.text('Cerca de ti'), findsOneWidget);
  });

  testWidgets('con lugar elegido muestra su nombre y permite volver a mi ubicación', (tester) async {
    await montar(tester, _panel());
    final e = _estadoDe(tester)..ubicacion = centroLaPaz;
    e.elegirLugar(const LatLng(-16.51, -68.13), nombre: 'Sopocachi');
    await tester.pumpAndSettle();
    expect(find.text('Cerca de Sopocachi'), findsOneWidget);
    await tester.tap(find.text('Volver a mi ubicación'));
    await tester.pumpAndSettle();
    expect(find.text('Cerca de ti'), findsOneWidget);
  });
}
