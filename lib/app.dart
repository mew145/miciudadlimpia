import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'core/iconos.dart';

import 'package:provider/provider.dart';

import 'core/tema/colores.dart';
import 'core/tema/tema.dart';
import 'estado/ajustes.dart';
import 'features/ajustes/pantalla_ajustes.dart';
import 'features/detalle/pantalla_detalle.dart';
import 'features/guia/pantalla_guia.dart';
import 'features/mapa/pantalla_mapa.dart';
import 'features/rutas/pantalla_rutas.dart';

final _router = GoRouter(
  routes: [
    GoRoute(path: '/', builder: (_, _) => const PantallaMapa()),
    GoRoute(
      path: '/punto/:id',
      builder: (_, s) => PantallaDetalle(idPunto: s.pathParameters['id']!),
    ),
    GoRoute(path: '/rutas', builder: (_, _) => const PantallaRutas()),
    GoRoute(path: '/guia', builder: (_, _) => const PantallaGuia()),
    GoRoute(path: '/ajustes', builder: (_, _) => const PantallaAjustes()),
    GoRoute(path: '/reportar', builder: (_, _) => const _ProximamenteConCuenta()),
  ],
);

class MiCiudadLimpiaApp extends StatelessWidget {
  const MiCiudadLimpiaApp({super.key});

  @override
  Widget build(BuildContext context) {
    final ajustes = context.watch<Ajustes>();
    ThemeData tema(bool oscuro) =>
        construirTema(ColoresApp.crear(oscuro: oscuro, acento: ajustes.acento, altoContraste: ajustes.altoContraste));
    return MaterialApp.router(
      title: 'Mi Ciudad Limpia',
      debugShowCheckedModeBanner: false,
      theme: tema(false),
      darkTheme: tema(true),
      themeMode: ajustes.tema,
      themeAnimationDuration: ajustes.reducirAnimaciones ? Duration.zero : const Duration(milliseconds: 250),
      routerConfig: _router,
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(textScaler: TextScaler.linear(mq.textScaler.scale(1) * ajustes.escalaTexto)),
          child: child!,
        );
      },
    );
  }
}

/// Reportar requiere cuenta; se habilita al conectar Firebase Authentication.
class _ProximamenteConCuenta extends StatelessWidget {
  const _ProximamenteConCuenta();

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.pop(),
          tooltip: 'Volver',
          icon: const Icon(IconosRegular.caretLeft),
        ),
        title: const Text('Reportar un problema'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Text(
          'Para reportar un contenedor lleno o un punto cerrado necesitas iniciar sesión. El inicio de sesión se activa en la próxima versión.',
          style: textos.bodyLarge,
        ),
      ),
    );
  }
}
