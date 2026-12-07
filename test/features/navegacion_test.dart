import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mi_ciudad_limpia/app.dart' show idiomaApp, localizacionesApp, idiomasApp;
import 'package:mi_ciudad_limpia/core/tema/colores.dart';
import 'package:mi_ciudad_limpia/core/tema/tema.dart';
import 'package:mi_ciudad_limpia/features/comun/componentes.dart';
import 'package:mi_ciudad_limpia/features/navegacion/pantalla_no_encontrada.dart';

Widget _app(GoRouter router) => MaterialApp.router(
  theme: construirTema(ColoresApp.crear(oscuro: false, acento: Acento.pino)),
  locale: idiomaApp,
  supportedLocales: idiomasApp,
  localizationsDelegates: localizacionesApp,
  routerConfig: router,
);

GoRouter _router(String inicio) => GoRouter(
  initialLocation: inicio,
  errorBuilder: (_, _) => const PantallaNoEncontrada(),
  routes: [
    GoRoute(
      path: '/',
      builder: (_, _) => const Scaffold(body: Text('Inicio')),
    ),
    GoRoute(
      path: '/detalle',
      builder: (context, _) => Scaffold(
        body: TextButton(onPressed: () => volverOIrAlMapa(context), child: const Text('Volver')),
      ),
    ),
  ],
);

void main() {
  testWidgets('sin historial, volver lleva al mapa en vez de fallar', (tester) async {
    await tester.pumpWidget(_app(_router('/detalle')));
    await tester.tap(find.text('Volver'));
    await tester.pumpAndSettle();
    expect(find.text('Inicio'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('con historial, volver regresa a la pantalla anterior', (tester) async {
    final router = _router('/');
    await tester.pumpWidget(_app(router));
    router.push('/detalle');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Volver'));
    await tester.pumpAndSettle();
    expect(find.text('Inicio'), findsOneWidget);
  });

  testWidgets('una dirección que no existe muestra una página en español', (tester) async {
    await tester.pumpWidget(_app(_router('/no-existe')));
    await tester.pumpAndSettle();
    expect(find.text('Esta página no existe'), findsOneWidget);
    expect(find.textContaining('GoException'), findsNothing);
    await tester.tap(find.text('Ir al mapa'));
    await tester.pumpAndSettle();
    expect(find.text('Inicio'), findsOneWidget);
  });

  testWidgets('los textos propios de Flutter salen en español', (tester) async {
    await tester.pumpWidget(_app(_router('/')));
    await tester.pumpAndSettle();
    final l = MaterialLocalizations.of(tester.element(find.text('Inicio')));
    expect(l.cancelButtonLabel.toLowerCase(), 'cancelar');
    expect(l.backButtonTooltip, 'Atrás');
  });
}
