import 'package:cloud_firestore/cloud_firestore.dart';

import 'modelos.dart';

/// Caché local de Firestore: el mapa funciona sin señal. En web, varias
/// pestañas abiertas la comparten (con el modo de una sola pestaña, la segunda
/// pierde la caché y deja un aviso en la consola).
const ajustesFirestore = Settings(
  persistenceEnabled: true,
  webPersistentTabManager: WebPersistentMultipleTabManager(),
);

/// Documento de `puntos_reciclaje` -> modelo (GeoPoint y Timestamp a tipos de Dart).
PuntoReciclaje puntoDesdeFirestore(String id, Map<String, dynamic> datos) {
  final m = Map<String, dynamic>.from(datos);
  final ubicacion = m['ubicacion'];
  if (ubicacion is GeoPoint) {
    m['lat'] = ubicacion.latitude;
    m['lng'] = ubicacion.longitude;
  }
  final actualizado = m['actualizadoEn'];
  if (actualizado is Timestamp) m['actualizadoEn'] = actualizado.toDate();
  return PuntoReciclaje.desdeMapa(id, m);
}

/// Modelo -> documento: GeoPoint en `ubicacion`, sin lat/lng sueltos.
Map<String, dynamic> puntoAFirestore(PuntoReciclaje p) {
  final m = p.aMapa()
    ..remove('lat')
    ..remove('lng');
  m['ubicacion'] = GeoPoint(p.ubicacion.latitude, p.ubicacion.longitude);
  return m;
}

/// Mensajes claros para los errores de Firebase Authentication.
String mensajeErrorAuth(String codigo) => switch (codigo) {
  'invalid-credential' || 'wrong-password' || 'user-not-found' => 'Correo o contraseña incorrectos.',
  'email-already-in-use' => 'Ya existe una cuenta con ese correo. Inicia sesión o recupera tu contraseña.',
  'weak-password' => 'La contraseña debe tener al menos 6 caracteres.',
  'invalid-email' => 'El correo no tiene un formato válido.',
  'network-request-failed' => 'Sin conexión. Revisa tu internet e intenta de nuevo.',
  'too-many-requests' => 'Demasiados intentos seguidos. Espera unos minutos e intenta de nuevo.',
  'user-disabled' => 'Esta cuenta está desactivada.',
  'requires-recent-login' =>
    'Por seguridad, cierra sesión, vuelve a entrar y elimina la cuenta en los 5 minutos siguientes.',
  'popup-closed-by-user' || 'cancelado' => 'Cancelaste el inicio de sesión con Google.',
  _ => 'No se pudo completar. Intenta de nuevo en un momento.',
};
