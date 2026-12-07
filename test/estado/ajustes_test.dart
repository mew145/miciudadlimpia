import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mi_ciudad_limpia/core/residuos.dart';
import 'package:mi_ciudad_limpia/core/tema/colores.dart';
import 'package:mi_ciudad_limpia/estado/ajustes.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('por defecto el mapa abre con basureros y rutas cercanas', () async {
    final a = Ajustes(await SharedPreferences.getInstance());
    expect(a.capaBasureros, isTrue);
    expect(a.capaRutasCerca, isTrue);
  });

  test('el valor viejo "apagado" no se arrastra a las claves nuevas', () async {
    SharedPreferences.setMockInitialValues({'ajuste_capaContenedores': false, 'ajuste_capaRutas': false});
    final a = Ajustes(await SharedPreferences.getInstance());
    a.aplicarMapa({'capaContenedores': false, 'capaRutas': false});
    expect(a.capaBasureros, isTrue);
    expect(a.capaRutasCerca, isTrue);
  });

  test('aMapa y aplicarMapa llevan los ajustes a otro dispositivo', () async {
    final origen = Ajustes(await SharedPreferences.getInstance())
      ..nuevoTema = ThemeMode.dark
      ..nuevoAcento = Acento.lago
      ..nuevoRadioCercanos = 2000
      ..nuevoFiltroInicial = FiltroResiduo.vidrio
      ..nuevaHora24 = false;
    final mapa = origen.aMapa();

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final destino = Ajustes(prefs);
    var avisos = 0;
    destino.addListener(() => avisos++);
    destino.aplicarMapa(mapa);

    expect(destino.tema, ThemeMode.dark);
    expect(destino.acento, Acento.lago);
    expect(destino.radioCercanos, 2000);
    expect(destino.filtroInicial, FiltroResiduo.vidrio);
    expect(destino.hora24, isFalse);
    expect(avisos, 1, reason: 'aplicar avisa una sola vez');
    expect(Ajustes(prefs).acento, Acento.lago, reason: 'queda guardado en el dispositivo');
  });

  test('aplicarMapa ignora valores desconocidos o dañados', () async {
    final a = Ajustes(await SharedPreferences.getInstance());
    a.aplicarMapa({'tema': 99, 'acento': 'x', 'radioCercanos': 'mucho', 'hora24': false});
    expect(a.tema, ThemeMode.system);
    expect(a.acento, Acento.pino);
    expect(a.radioCercanos, 1000);
    expect(a.hora24, isFalse);
  });
}
