/// Horarios de atención de los puntos de reciclaje y su estado actual.
library;

class FranjaHorario {
  const FranjaHorario({required this.dias, required this.abre, required this.cierra});

  /// Días de la semana: 1 = lunes … 7 = domingo (igual que DateTime.weekday).
  final List<int> dias;

  /// Hora en formato "HH:mm".
  final String abre;
  final String cierra;

  int get abreMin => _minutos(abre);
  int get cierraMin => _minutos(cierra);

  factory FranjaHorario.desdeMapa(Map<String, dynamic> m) => FranjaHorario(
    dias: (m['dias'] as List).map((d) => (d as num).toInt()).toList(),
    abre: m['abre'] as String,
    cierra: m['cierra'] as String,
  );

  Map<String, dynamic> aMapa() => {'dias': dias, 'abre': abre, 'cierra': cierra};
}

enum TipoApertura { siempre, abierto, cerrado }

class EstadoApertura {
  const EstadoApertura(this.tipo, {this.hora, this.diasHasta = 0, this.diaSemana});

  final TipoApertura tipo;

  /// Abierto: hora de cierre. Cerrado: próxima hora de apertura.
  final String? hora;

  /// Cerrado: en cuántos días abre (0 = hoy).
  final int diasHasta;
  final int? diaSemana;
}

EstadoApertura estadoApertura(List<FranjaHorario> franjas, DateTime ahora) {
  if (franjas.isEmpty) return const EstadoApertura(TipoApertura.siempre);
  final minutos = ahora.hour * 60 + ahora.minute;
  final hoy = _franjasDelDia(franjas, ahora.weekday);
  for (final f in hoy) {
    if (f.abreMin <= minutos && minutos < f.cierraMin) {
      return EstadoApertura(TipoApertura.abierto, hora: f.cierra);
    }
  }
  for (final f in hoy) {
    if (f.abreMin > minutos) {
      return EstadoApertura(TipoApertura.cerrado, hora: f.abre, diaSemana: ahora.weekday);
    }
  }
  for (var d = 1; d <= 7; d++) {
    final dia = (ahora.weekday - 1 + d) % 7 + 1;
    final delDia = _franjasDelDia(franjas, dia);
    if (delDia.isNotEmpty) {
      return EstadoApertura(TipoApertura.cerrado, hora: delDia.first.abre, diasHasta: d, diaSemana: dia);
    }
  }
  return const EstadoApertura(TipoApertura.cerrado);
}

String textoEstado(EstadoApertura e, {bool hora24 = true}) {
  switch (e.tipo) {
    case TipoApertura.siempre:
      return 'Disponible todo el día';
    case TipoApertura.abierto:
      return 'Abierto, cierra a las ${formatoHora(e.hora!, hora24: hora24)}';
    case TipoApertura.cerrado:
      if (e.hora == null) return 'Cerrado';
      final hora = formatoHora(e.hora!, hora24: hora24);
      if (e.diasHasta == 0) return 'Cerrado, abre a las $hora';
      if (e.diasHasta == 1) return 'Cerrado, abre mañana a las $hora';
      return 'Cerrado, abre el ${_nombreDia[e.diaSemana!]!.toLowerCase()} a las $hora';
  }
}

/// "08:00" -> "8:00" (24 h) o "8:00 a. m." (12 h).
String formatoHora(String hhmm, {bool hora24 = true}) {
  final total = _minutos(hhmm);
  final h = total ~/ 60, m = (total % 60).toString().padLeft(2, '0');
  if (hora24) return '$h:$m';
  final h12 = h % 12 == 0 ? 12 : h % 12;
  return '$h12:$m ${h < 12 ? 'a. m.' : 'p. m.'}';
}

/// Líneas legibles agrupando días con el mismo horario:
/// "Lunes a viernes: 8:00 a 12:00 y 14:30 a 18:30", "Sábado y domingo: cerrado".
List<String> resumenHorario(List<FranjaHorario> franjas, {bool hora24 = true}) {
  if (franjas.isEmpty) return const ['Todos los días, a cualquier hora'];
  String firma(int dia) {
    final delDia = _franjasDelDia(franjas, dia);
    if (delDia.isEmpty) return 'cerrado';
    return delDia
        .map((f) => '${formatoHora(f.abre, hora24: hora24)} a ${formatoHora(f.cierra, hora24: hora24)}')
        .join(' y ');
  }

  final lineas = <String>[];
  var inicio = 1;
  for (var dia = 2; dia <= 8; dia++) {
    if (dia == 8 || firma(dia) != firma(inicio)) {
      final fin = dia - 1;
      final dias = inicio == fin
          ? _nombreDia[inicio]!
          : fin - inicio == 1
          ? '${_nombreDia[inicio]} y ${_nombreDia[fin]!.toLowerCase()}'
          : '${_nombreDia[inicio]} a ${_nombreDia[fin]!.toLowerCase()}';
      lineas.add('$dias: ${firma(inicio)}');
      inicio = dia;
    }
  }
  return lineas;
}

/// Mensaje para el formulario si el horario no es válido; null si está bien.
String? errorFranjas(List<FranjaHorario> franjas) {
  for (final f in franjas) {
    if (f.dias.isEmpty) return 'Revisa el horario: elige los días de cada tramo.';
    if (f.abreMin >= f.cierraMin) return 'Revisa el horario: la hora de cierre debe ser posterior a la de apertura.';
  }
  for (var i = 0; i < franjas.length; i++) {
    for (var j = i + 1; j < franjas.length; j++) {
      final a = franjas[i], b = franjas[j];
      final mismoDia = a.dias.any(b.dias.contains);
      if (mismoDia && a.abreMin < b.cierraMin && b.abreMin < a.cierraMin) {
        return 'Revisa el horario: dos tramos se cruzan el mismo día.';
      }
    }
  }
  return null;
}

List<FranjaHorario> _franjasDelDia(List<FranjaHorario> franjas, int dia) =>
    franjas.where((f) => f.dias.contains(dia)).toList()..sort((a, b) => a.abreMin.compareTo(b.abreMin));

int _minutos(String hhmm) {
  final partes = hhmm.split(':');
  return int.parse(partes[0]) * 60 + int.parse(partes[1]);
}

const _nombreDia = {1: 'Lunes', 2: 'Martes', 3: 'Miércoles', 4: 'Jueves', 5: 'Viernes', 6: 'Sábado', 7: 'Domingo'};
