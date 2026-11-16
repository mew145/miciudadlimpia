import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../app.dart';
import '../estado/ajustes.dart';

/// Avisos de la ciudad con Firebase Cloud Messaging (plan gratuito).
/// Se envían desde la consola de Firebase al tema "general".
///
/// En Android el dispositivo se suscribe al tema según el ajuste "Avisos de
/// la ciudad". En web la suscripción a temas no existe del lado del cliente,
/// así que por ahora los avisos llegan solo a Android.
class Notificaciones {
  static const tema = 'general';
  static bool? _suscrito;

  static Future<void> iniciar(Ajustes ajustes) async {
    if (kIsWeb) return;
    FirebaseMessaging.onMessage.listen((mensaje) {
      final n = mensaje.notification;
      if (n == null) return;
      mensajeroGlobal.currentState?.showSnackBar(
        SnackBar(duration: const Duration(seconds: 6), content: Text([n.title, n.body].nonNulls.join('\n'))),
      );
    });
    await _aplicar(ajustes.avisosGenerales);
    ajustes.addListener(() => _aplicar(ajustes.avisosGenerales));
  }

  static Future<void> _aplicar(bool activar) async {
    if (_suscrito == activar) return;
    _suscrito = activar;
    final m = FirebaseMessaging.instance;
    try {
      if (activar) {
        final permiso = await m.requestPermission();
        if (permiso.authorizationStatus == AuthorizationStatus.denied) return;
        await m.subscribeToTopic(tema);
      } else {
        await m.unsubscribeFromTopic(tema);
      }
    } catch (e) {
      debugPrint('No se pudo actualizar la suscripción a avisos: $e');
      _suscrito = null;
    }
  }
}
