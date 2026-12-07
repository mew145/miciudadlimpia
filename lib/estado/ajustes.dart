import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/residuos.dart';
import '../core/tema/colores.dart';

enum EstiloMapa {
  automatico('Según el tema'),
  claro('Claro suave'),
  oscuro('Oscuro'),
  estandar('OpenStreetMap original');

  const EstiloMapa(this.nombre);
  final String nombre;
}

/// Preferencias del usuario. Se guardan en el dispositivo y, con sesión
/// iniciada, también en `usuarios/{uid}.preferencias` (ver
/// servicios/sincronizar_ajustes.dart) para llevarlas a otros dispositivos.
class Ajustes extends ChangeNotifier {
  Ajustes(this._prefs) {
    aplicarMapa(_leerPrefs(), avisar: false, guardar: false);
  }

  final SharedPreferences _prefs;

  ThemeMode tema = ThemeMode.system;
  Acento acento = Acento.pino;
  double escalaTexto = 1.0;
  bool altoContraste = false;
  bool reducirAnimaciones = false;
  EstiloMapa estiloMapa = EstiloMapa.automatico;
  int radioCercanos = 1000;
  // El mapa abre con lo principal: basureros y las rutas que pasan cerca.
  // Claves nuevas (antes capaContenedores/capaRutas, apagadas por defecto)
  // para que el valor viejo guardado no oculte lo principal.
  bool capaBasureros = true;
  bool capaRutasCerca = true;
  FiltroResiduo filtroInicial = FiltroResiduo.todo;
  bool hora24 = true;
  bool avisosGenerales = true;
  bool avisosMisPuntos = true;
  bool bienvenidaVista = false;

  static const radios = [300, 500, 1000, 2000];
  static const escalas = [0.9, 1.0, 1.15];

  /// Ajustes como mapa simple (nombres de enum, números y booleanos).
  Map<String, dynamic> aMapa() => {
    'tema': tema.name,
    'acento': acento.name,
    'escalaTexto': escalaTexto,
    'altoContraste': altoContraste,
    'reducirAnimaciones': reducirAnimaciones,
    'estiloMapa': estiloMapa.name,
    'radioCercanos': radioCercanos,
    'capaBasureros': capaBasureros,
    'capaRutasCerca': capaRutasCerca,
    'filtroInicial': filtroInicial.name,
    'hora24': hora24,
    'avisosGenerales': avisosGenerales,
    'avisosMisPuntos': avisosMisPuntos,
  };

  /// Aplica ajustes recibidos (de otro dispositivo o del almacenamiento local).
  /// Los valores ausentes o inválidos se ignoran y queda el valor actual.
  void aplicarMapa(Map<String, dynamic> m, {bool avisar = true, bool guardar = true}) {
    T? enumDe<T extends Enum>(List<T> valores, Object? v) => valores.where((e) => e.name == v).firstOrNull;
    bool? boolDe(Object? v) => v is bool ? v : null;

    tema = enumDe(ThemeMode.values, m['tema']) ?? tema;
    acento = enumDe(Acento.values, m['acento']) ?? acento;
    final escala = m['escalaTexto'];
    if (escala is num && escalas.contains(escala.toDouble())) escalaTexto = escala.toDouble();
    altoContraste = boolDe(m['altoContraste']) ?? altoContraste;
    reducirAnimaciones = boolDe(m['reducirAnimaciones']) ?? reducirAnimaciones;
    estiloMapa = enumDe(EstiloMapa.values, m['estiloMapa']) ?? estiloMapa;
    final radio = m['radioCercanos'];
    if (radio is num && radios.contains(radio.toInt())) radioCercanos = radio.toInt();
    capaBasureros = boolDe(m['capaBasureros']) ?? capaBasureros;
    capaRutasCerca = boolDe(m['capaRutasCerca']) ?? capaRutasCerca;
    filtroInicial = enumDe(FiltroResiduo.values, m['filtroInicial']) ?? filtroInicial;
    hora24 = boolDe(m['hora24']) ?? hora24;
    avisosGenerales = boolDe(m['avisosGenerales']) ?? avisosGenerales;
    avisosMisPuntos = boolDe(m['avisosMisPuntos']) ?? avisosMisPuntos;
    if (guardar) _guardarPrefs();
    if (avisar) notifyListeners();
  }

  Map<String, dynamic> _leerPrefs() {
    final m = <String, dynamic>{};
    for (final clave in aMapa().keys) {
      final v = _prefs.get('ajuste_$clave');
      if (v != null) m[clave] = v;
    }
    bienvenidaVista = _prefs.getBool('bienvenidaVista') ?? false;
    return m;
  }

  void _guardarPrefs() {
    aMapa().forEach((clave, v) {
      final k = 'ajuste_$clave';
      switch (v) {
        case bool b:
          _prefs.setBool(k, b);
        case int i:
          _prefs.setInt(k, i);
        case double d:
          _prefs.setDouble(k, d);
        case String s:
          _prefs.setString(k, s);
      }
    });
  }

  void _cambiar(void Function() cambio) {
    cambio();
    _guardarPrefs();
    notifyListeners();
  }

  set nuevoTema(ThemeMode v) => _cambiar(() => tema = v);
  set nuevoAcento(Acento v) => _cambiar(() => acento = v);
  set nuevaEscalaTexto(double v) => _cambiar(() => escalaTexto = v);
  set nuevoAltoContraste(bool v) => _cambiar(() => altoContraste = v);
  set nuevoReducirAnimaciones(bool v) => _cambiar(() => reducirAnimaciones = v);
  set nuevoEstiloMapa(EstiloMapa v) => _cambiar(() => estiloMapa = v);
  set nuevoRadioCercanos(int v) => _cambiar(() => radioCercanos = v);
  set nuevaCapaBasureros(bool v) => _cambiar(() => capaBasureros = v);
  set nuevaCapaRutasCerca(bool v) => _cambiar(() => capaRutasCerca = v);
  set nuevoFiltroInicial(FiltroResiduo v) => _cambiar(() => filtroInicial = v);
  set nuevaHora24(bool v) => _cambiar(() => hora24 = v);
  set nuevosAvisosGenerales(bool v) => _cambiar(() => avisosGenerales = v);
  set nuevosAvisosMisPuntos(bool v) => _cambiar(() => avisosMisPuntos = v);

  void marcarBienvenidaVista() {
    bienvenidaVista = true;
    _prefs.setBool('bienvenidaVista', true);
    notifyListeners();
  }

  /// Animaciones activas: ni el usuario ni el sistema pidieron reducirlas.
  bool animar(BuildContext context) => !reducirAnimaciones && !MediaQuery.disableAnimationsOf(context);
}
