import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/tema/colores.dart';
import 'core/tema/tema.dart';
import 'estado/ajustes.dart';
import 'estado/sesion.dart';
import 'features/admin/pantalla_admin.dart';
import 'features/ajustes/pantalla_ajustes.dart';
import 'features/cuenta/pantalla_cuenta.dart';
import 'features/detalle/pantalla_detalle.dart';
import 'features/guia/pantalla_guia.dart';
import 'features/mapa/pantalla_mapa.dart';
import 'features/navegacion/estructura_principal.dart';
import 'features/puntos/pantalla_editar_punto.dart';
import 'features/puntos/pantalla_mis_puntos.dart';
import 'features/reportes/pantalla_reportar.dart';
import 'features/rutas/pantalla_rutas.dart';

/// Mensajes globales (por ejemplo, notificaciones recibidas con la app abierta).
final mensajeroGlobal = GlobalKey<ScaffoldMessengerState>();

/// Rutas que requieren sesión iniciada.
const _protegidas = ['/punto-nuevo', '/editar', '/mis-puntos', '/reportar', '/admin'];

final _raiz = GlobalKey<NavigatorState>();

GoRouter crearRouter(SesionEstado sesion) => GoRouter(
  navigatorKey: _raiz,
  refreshListenable: sesion,
  redirect: (context, estado) {
    final ruta = estado.matchedLocation;
    final protegida = _protegidas.any(ruta.startsWith);
    if (protegida && !sesion.cargando && !sesion.conSesion) {
      return '/cuenta?volver=${Uri.encodeComponent(estado.uri.toString())}';
    }
    return null;
  },
  routes: [
    // Pestañas principales: se mantienen vivas al cambiar entre ellas.
    StatefulShellRoute.indexedStack(
      builder: (context, estado, navegacion) => EstructuraPrincipal(navegacion: navegacion),
      branches: [
        StatefulShellBranch(
          routes: [GoRoute(path: '/', builder: (_, _) => const PantallaMapa())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: '/rutas', builder: (_, _) => const PantallaRutas())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: '/guia', builder: (_, _) => const PantallaGuia())],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/cuenta',
              builder: (_, s) => PantallaCuenta(volverA: s.uri.queryParameters['volver']),
            ),
          ],
        ),
      ],
    ),
    // Pantallas que se abren encima de las pestañas.
    GoRoute(
      parentNavigatorKey: _raiz,
      path: '/punto/:id',
      builder: (_, s) => PantallaDetalle(idPunto: s.pathParameters['id']!),
    ),
    GoRoute(parentNavigatorKey: _raiz, path: '/ajustes', builder: (_, _) => const PantallaAjustes()),
    GoRoute(parentNavigatorKey: _raiz, path: '/mis-puntos', builder: (_, _) => const PantallaMisPuntos()),
    GoRoute(parentNavigatorKey: _raiz, path: '/punto-nuevo', builder: (_, _) => const PantallaEditarPunto()),
    GoRoute(
      parentNavigatorKey: _raiz,
      path: '/editar/:id',
      builder: (_, s) => PantallaEditarPunto(idPunto: s.pathParameters['id']),
    ),
    GoRoute(
      parentNavigatorKey: _raiz,
      path: '/reportar',
      builder: (_, s) => PantallaReportar(idPunto: s.uri.queryParameters['punto']),
    ),
    GoRoute(parentNavigatorKey: _raiz, path: '/admin', builder: (_, _) => const PantallaAdmin()),
  ],
);

class MiCiudadLimpiaApp extends StatefulWidget {
  const MiCiudadLimpiaApp({super.key});

  @override
  State<MiCiudadLimpiaApp> createState() => _MiCiudadLimpiaAppState();
}

class _MiCiudadLimpiaAppState extends State<MiCiudadLimpiaApp> {
  late final GoRouter _router = crearRouter(context.read<SesionEstado>());

  @override
  Widget build(BuildContext context) {
    final ajustes = context.watch<Ajustes>();
    ThemeData tema(bool oscuro) =>
        construirTema(ColoresApp.crear(oscuro: oscuro, acento: ajustes.acento, altoContraste: ajustes.altoContraste));
    return MaterialApp.router(
      title: 'Mi Ciudad Limpia',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: mensajeroGlobal,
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
