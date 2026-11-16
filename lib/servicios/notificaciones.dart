import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../app.dart';
import '../core/config.dart';
import '../estado/ajustes.dart';

/// Avisos de la ciudad con Firebase Cloud Messaging (plan gratuito).
/// Se envían desde la consola de Firebase al tema "general".
///
/// En Android el dispositivo se suscribe al tema según el ajuste "Avisos de
/// la ciudad". En web no hay temas: el navegador se registra con la clave
/// VAPID y recibe los avisos enviados a la app web desde la consola.
class Notificaciones {
  static const tema = 'general';
  static bool? _suscrito;

  /// En web los avisos necesitan la clave VAPID (core/config.dart).
  static bool get disponibleEnWeb => claveVapidWeb.isNotEmpty;

  static Future<void> iniciar(Ajustes ajustes) async {
    FirebaseMessaging.onMessage.listen((mensaje) {
      final n = mensaje.notification;
      if (n == null) return;
      mensajeroGlobal.currentState?.showSnackBar(
        SnackBar(duration: const Duration(seconds: 6), content: Text([n.title, n.body].nonNulls.join('. '))),
      );
    });
    if (kIsWeb) {
      // No se pide permiso al abrir la página: solo se renueva si ya estaba concedido.
      if (!disponibleEnWeb || !ajustes.avisosGenerales) return;
      final estado = await FirebaseMessaging.instance.getNotificationSettings();
      if (estado.authorizationStatus == AuthorizationStatus.authorized) await _tokenWeb();
      return;
    }
    await _aplicar(ajustes.avisosGenerales);
    ajustes.addListener(() => _aplicar(ajustes.avisosGenerales));
  }

  /// Web: pide permiso al navegador (llamar desde un toque del usuario).
  static Future<bool> activarEnWeb() async {
    if (!disponibleEnWeb) return false;
    final permiso = await FirebaseMessaging.instance.requestPermission();
    if (permiso.authorizationStatus != AuthorizationStatus.authorized) return false;
    return _tokenWeb();
  }

  /// Web: el navegador queda registrado para los avisos que se envían desde
  /// la consola de Firebase a la app web (los temas no existen en web).
  static Future<bool> _tokenWeb() async {
    try {
      final m = FirebaseMessaging.instance;
      final registrado = m.onRegistered.first.timeout(const Duration(seconds: 20));
      await m.register(vapidKey: claveVapidWeb);
      return (await registrado).isNotEmpty;
    } catch (e) {
      debugPrint('No se pudo registrar este navegador para avisos: $e');
      return false;
    }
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
