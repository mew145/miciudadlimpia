import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/firestore_repos.dart';
import 'data/repositorios.dart';
import 'estado/ajustes.dart';
import 'estado/mapa_estado.dart';
import 'estado/sesion.dart';
import 'firebase_options.dart';
import 'servicios/avisos_mis_puntos.dart';
import 'servicios/notificaciones.dart';
import 'servicios/sincronizar_ajustes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Guarda en el dispositivo lo último que se leyó: el mapa funciona sin señal.
  FirebaseFirestore.instance.settings = const Settings(persistenceEnabled: true);

  final prefs = await SharedPreferences.getInstance();
  final ajustes = Ajustes(prefs);
  final sesion = SesionEstado();
  AvisosMisPuntos(sesion, ajustes, prefs);
  SincronizarAjustes(sesion, ajustes);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: ajustes),
        ChangeNotifierProvider.value(value: sesion),
        ChangeNotifierProvider(
          create: (_) => MapaEstado(
            ajustes: ajustes,
            repositorio: PuntosFirestore(rootBundle),
            datos: DatosMunicipales.cargar(rootBundle),
          ),
        ),
      ],
      child: const MiCiudadLimpiaApp(),
    ),
  );

  if (!kIsWeb) Notificaciones.iniciar(ajustes);
}
