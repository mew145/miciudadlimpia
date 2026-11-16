import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/repositorios.dart';
import 'estado/ajustes.dart';
import 'estado/mapa_estado.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final ajustes = Ajustes(prefs);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: ajustes),
        ChangeNotifierProvider(
          create: (_) => MapaEstado(
            ajustes: ajustes,
            repositorio: PuntosDesdeAssets(rootBundle),
            datos: DatosMunicipales.cargar(rootBundle),
          ),
        ),
      ],
      child: const MiCiudadLimpiaApp(),
    ),
  );
}
