import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:mi_ciudad_limpia/core/residuos.dart';
import 'package:mi_ciudad_limpia/core/tema/colores.dart';
import 'package:mi_ciudad_limpia/core/tema/tema.dart';
import 'package:mi_ciudad_limpia/data/modelos.dart';
import 'package:mi_ciudad_limpia/data/repositorios.dart';
import 'package:mi_ciudad_limpia/estado/ajustes.dart';
import 'package:mi_ciudad_limpia/estado/mapa_estado.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RepoFijo implements PuntosRepositorio {
  RepoFijo([this.puntos = const []]);
  final List<PuntoReciclaje> puntos;
  @override
  Stream<List<PuntoReciclaje>> puntosAprobados() => Stream.value(puntos);
}

/// Isla verde a ~330 m del centro.
final islaDePrueba = PuntoReciclaje(
  id: 'isla',
  nombre: 'Isla verde Plaza Sucre',
  categoria: CategoriaPunto.islaVerde,
  ubicacion: const LatLng(-16.4987, -68.1335),
  tipos: const {TipoResiduo.plastico, TipoResiduo.vidrio},
);

final datosDePrueba = DatosMunicipales(
  contenedores: const [
    Contenedor(ubicacion: centroLaPaz, capacidad: '3,2 m³', zona: 'Sopocachi', macrodistrito: 'Cotahuma'),
  ],
  rutas: [
    Ruta(
      nombre: 'SOPOCACHI BAJO - SAN JORGE',
      servicio: 'RECOLECCION CARGA LATERAL NOCTURNA',
      turno: Turno.noche,
      lineas: const [
        [LatLng(-16.4962, -68.1345), LatLng(-16.4962, -68.1325)],
      ],
    ),
  ],
  zonas: const [],
  fechaDescarga: null,
);

Future<void> montar(
  WidgetTester tester,
  Widget pantalla, {
  Future<DatosMunicipales>? datos,
  List<PuntoReciclaje> puntos = const [],
}) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final ajustes = Ajustes(await SharedPreferences.getInstance());
  final mapa = MapaEstado(ajustes: ajustes, repositorio: RepoFijo(puntos), datos: datos ?? Future.value(datosDePrueba));
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: ajustes),
        ChangeNotifierProvider.value(value: mapa),
      ],
      child: MaterialApp(
        theme: construirTema(ColoresApp.crear(oscuro: false, acento: Acento.pino)),
        home: pantalla,
      ),
    ),
  );
  await tester.pumpAndSettle();
}
