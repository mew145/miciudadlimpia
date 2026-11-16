import 'package:flutter/animation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// Mueve la cámara del mapa con una transición suave, o de golpe si las
/// animaciones están desactivadas.
Future<void> moverCamara(
  MapController controlador,
  TickerProvider vsync,
  LatLng destino, {
  double? zoom,
  bool animar = true,
}) async {
  final camara = controlador.camera;
  final zoomFinal = zoom ?? camara.zoom;
  if (!animar) {
    controlador.move(destino, zoomFinal);
    return;
  }
  final control = AnimationController(vsync: vsync, duration: const Duration(milliseconds: 550));
  final curva = CurvedAnimation(parent: control, curve: Curves.easeInOutCubic);
  final lat = Tween(begin: camara.center.latitude, end: destino.latitude);
  final lng = Tween(begin: camara.center.longitude, end: destino.longitude);
  final z = Tween(begin: camara.zoom, end: zoomFinal);
  curva.addListener(() {
    controlador.move(LatLng(lat.evaluate(curva), lng.evaluate(curva)), z.evaluate(curva));
  });
  try {
    await control.forward().orCancel;
  } on TickerCanceled {
    // La pantalla se cerró durante la animación.
  } finally {
    control.dispose();
  }
}
