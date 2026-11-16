// Pruebas de accesibilidad con las pautas de Flutter:
// - androidTapTargetGuideline: objetos tocables de al menos 48 x 48 px.
// - labeledTapTargetGuideline: todo lo tocable tiene una etiqueta para el lector de pantalla.
// - textContrastGuideline: contraste de texto según WCAG AA.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mi_ciudad_limpia/core/residuos.dart';
import 'package:mi_ciudad_limpia/core/tema/colores.dart';
import 'package:mi_ciudad_limpia/core/tema/tema.dart';
import 'package:mi_ciudad_limpia/data/modelos.dart';
import 'package:mi_ciudad_limpia/data/repositorios.dart';
import 'package:mi_ciudad_limpia/estado/ajustes.dart';
import 'package:mi_ciudad_limpia/estado/mapa_estado.dart';
import 'package:mi_ciudad_limpia/features/ajustes/pantalla_ajustes.dart';
import 'package:mi_ciudad_limpia/features/guia/pantalla_guia.dart';
import 'package:mi_ciudad_limpia/features/mapa/panel_cercanos.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Repo implements PuntosRepositorio {
  @override
  Stream<List<PuntoReciclaje>> puntosAprobados() => Stream.value([
    PuntoReciclaje(
      id: 'pv',
      nombre: 'Punto Verde Central',
      categoria: CategoriaPunto.puntoVerde,
      ubicacion: centroLaPaz,
      tipos: const {TipoResiduo.plastico, TipoResiduo.vidrio},
    ),
    PuntoReciclaje(
      id: 'isla',
      nombre: 'Isla verde Plaza Sucre',
      categoria: CategoriaPunto.islaVerde,
      ubicacion: centroLaPaz,
      tipos: const {TipoResiduo.papel},
    ),
  ]);
}

Future<void> _revisar(WidgetTester tester, Widget pantalla, {required bool oscuro}) async {
  final semantica = tester.ensureSemantics();
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues({});
  final ajustes = Ajustes(await SharedPreferences.getInstance());
  final mapa = MapaEstado(
    ajustes: ajustes,
    repositorio: _Repo(),
    datos: Future.value(const DatosMunicipales(contenedores: [], rutas: [], zonas: [], fechaDescarga: null)),
  );
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: ajustes),
        ChangeNotifierProvider.value(value: mapa),
      ],
      child: MaterialApp(
        theme: construirTema(ColoresApp.crear(oscuro: oscuro, acento: Acento.pino)),
        home: pantalla,
      ),
    ),
  );
  await tester.pumpAndSettle();

  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
  semantica.dispose();
}

void main() {
  for (final oscuro in [false, true]) {
    final tema = oscuro ? 'oscuro' : 'claro';

    testWidgets('Qué reciclar es accesible (tema $tema)', (tester) async {
      await _revisar(tester, const PantallaGuia(), oscuro: oscuro);
    });

    testWidgets('Ajustes es accesible (tema $tema)', (tester) async {
      await _revisar(tester, const PantallaAjustes(), oscuro: oscuro);
    });

    testWidgets('Lista "Cerca de ti" es accesible (tema $tema)', (tester) async {
      await _revisar(
        tester,
        Scaffold(
          body: PanelCercanos(scroll: ScrollController(), alElegir: (_) {}),
        ),
        oscuro: oscuro,
      );
    });
  }
}
