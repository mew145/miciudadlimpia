import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../estado/ajustes.dart';
import '../estado/sesion.dart';

/// Lleva los ajustes del usuario a `usuarios/{uid}.preferencias`.
///
/// - Al iniciar sesión: si la cuenta ya tiene ajustes guardados, se aplican en
///   este dispositivo (la cuenta manda). Si no tiene, se suben los locales.
/// - Después, cada cambio se sube con una pequeña espera para agrupar toques
///   seguidos en una sola escritura.
class SincronizarAjustes {
  SincronizarAjustes(this._sesion, this._ajustes) {
    _sesion.addListener(_alCambiarSesion);
    _ajustes.addListener(_alCambiarAjustes);
    _alCambiarSesion();
  }

  final SesionEstado _sesion;
  final Ajustes _ajustes;
  String? _uid;
  bool _listo = false;
  bool _aplicandoRemoto = false;
  Timer? _espera;

  Future<void> _alCambiarSesion() async {
    final uid = _sesion.uid;
    if (uid == _uid) return;
    _uid = uid;
    _listo = false;
    _espera?.cancel();
    if (uid == null) return;
    try {
      final doc = await FirebaseFirestore.instance.doc('usuarios/$uid').get();
      if (_uid != uid) return; // cambió la sesión mientras se leía
      final remotas = doc.data()?['preferencias'];
      if (remotas is Map) {
        _aplicandoRemoto = true;
        _ajustes.aplicarMapa(Map<String, dynamic>.from(remotas));
        _aplicandoRemoto = false;
      } else if (doc.exists) {
        await _subir();
      }
      _listo = true;
    } catch (e) {
      debugPrint('No se pudieron leer los ajustes de la cuenta: $e');
      _listo = true; // sin conexión: se sube en el próximo cambio
    }
  }

  void _alCambiarAjustes() {
    if (!_listo || _aplicandoRemoto || _uid == null) return;
    _espera?.cancel();
    _espera = Timer(const Duration(milliseconds: 1500), _subir);
  }

  Future<void> _subir() async {
    try {
      await _sesion.guardarPreferencias(_ajustes.aMapa());
    } catch (e) {
      debugPrint('No se pudieron guardar los ajustes en la cuenta: $e');
    }
  }
}
