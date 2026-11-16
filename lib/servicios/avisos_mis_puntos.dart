import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app.dart';
import '../data/firestore_repos.dart';
import '../data/modelos.dart';
import '../estado/ajustes.dart';
import '../estado/sesion.dart';

/// Mensajes para los puntos del usuario que pasaron de "pendiente" a
/// aprobado o rechazado desde la última vez que se guardaron sus estados.
List<String> mensajesDeCambio(Map<String, String> antes, List<PuntoReciclaje> ahora) {
  if (antes.isEmpty) return const [];
  return [
    for (final punto in ahora)
      if (antes[punto.id] == EstadoPunto.pendiente.name)
        if (punto.estado == EstadoPunto.aprobado)
          'Tu punto "${punto.nombre}" fue aprobado y ya aparece en el mapa.'
        else if (punto.estado == EstadoPunto.rechazado)
          'Tu punto "${punto.nombre}" no fue aprobado: ${punto.motivoRechazo ?? 'sin motivo indicado'}',
  ];
}

/// Avisos dentro de la app sobre los puntos que registró el usuario.
/// No necesita servidor: compara con el último estado guardado en el dispositivo.
class AvisosMisPuntos {
  AvisosMisPuntos(this._sesion, this._ajustes, this._prefs) {
    _sesion.addListener(_alCambiarSesion);
    _alCambiarSesion();
  }

  final SesionEstado _sesion;
  final Ajustes _ajustes;
  final SharedPreferences _prefs;
  StreamSubscription<List<PuntoReciclaje>>? _sub;
  String? _uid;

  void _alCambiarSesion() {
    if (_sesion.uid == _uid) return;
    _uid = _sesion.uid;
    _sub?.cancel();
    if (_uid == null) return;
    final clave = 'estadosMisPuntos_$_uid';
    _sub = PuntosFirestore.deUsuario(_uid!).listen((puntos) {
      final guardado = _prefs.getString(clave);
      final antes = guardado == null ? <String, String>{} : Map<String, String>.from(jsonDecode(guardado) as Map);
      if (_ajustes.avisosMisPuntos) {
        for (final m in mensajesDeCambio(antes, puntos)) {
          mensajeroGlobal.currentState?.showSnackBar(SnackBar(duration: const Duration(seconds: 6), content: Text(m)));
        }
      }
      _prefs.setString(clave, jsonEncode({for (final p in puntos) p.id: p.estado.name}));
    }, onError: (_) {});
  }
}
