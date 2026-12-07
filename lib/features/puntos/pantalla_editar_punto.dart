import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../core/horario.dart';
import '../../core/iconos.dart';
import '../../core/residuos.dart';
import '../../core/tema/colores.dart';
import '../../data/firestore_repos.dart';
import '../../data/modelos.dart';
import '../../estado/mapa_estado.dart';
import '../../estado/sesion.dart';
import '../comun/componentes.dart';

const _tiposElegibles = [
  TipoResiduo.plastico,
  TipoResiduo.papel,
  TipoResiduo.vidrio,
  TipoResiduo.metal,
  TipoResiduo.electronico,
  TipoResiduo.organico,
  TipoResiduo.aceite,
  TipoResiduo.pilas,
  TipoResiduo.otros,
];

const _categoriasElegibles = [
  CategoriaPunto.centroAcopio,
  CategoriaPunto.islaVerde,
  CategoriaPunto.contenedorDiferenciado,
  CategoriaPunto.otro,
];

class PantallaEditarPunto extends StatefulWidget {
  const PantallaEditarPunto({super.key, this.idPunto});

  /// Null para registrar un punto nuevo.
  final String? idPunto;

  @override
  State<PantallaEditarPunto> createState() => _PantallaEditarPuntoState();
}

class _PantallaEditarPuntoState extends State<PantallaEditarPunto> {
  final _form = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _direccion = TextEditingController();
  final _telefono = TextEditingController();
  final _notasHorario = TextEditingController();
  final _mapa = MapController();

  CategoriaPunto _categoria = CategoriaPunto.centroAcopio;
  final Set<TipoResiduo> _tipos = {};
  LatLng? _ubicacion;
  bool _todoElDia = false;

  /// Tramos del horario (el Punto Verde Central, por ejemplo, abre en la
  /// mañana y en la tarde). Se editan todos, así guardar no pierde ninguno.
  List<_Tramo> _tramos = [_Tramo()];
  bool _cargando = false;
  bool _guardando = false;
  String? _error;

  /// Punto tal como estaba antes de editar (null si es nuevo).
  PuntoReciclaje? _original;
  bool _verificados = true;

  bool get _nuevo => widget.idPunto == null;

  /// El administrador corrige el punto sin mandarlo a revisión.
  bool get _modoAdmin => context.read<SesionEstado>().esAdmin && !_nuevo;

  @override
  void initState() {
    super.initState();
    if (!_nuevo) _cargar();
  }

  Future<void> _cargar() async {
    setState(() => _cargando = true);
    // Los puntos municipales pueden estar solo en la app si aún no se cargaron a la nube.
    final locales = context.read<MapaEstado>().puntos;
    final p = await PuntosFirestore.leer(widget.idPunto!) ?? locales.where((x) => x.id == widget.idPunto).firstOrNull;
    if (!mounted) return;
    if (p == null) {
      setState(() {
        _cargando = false;
        _error = 'No encontramos este punto. Puede que lo hayan eliminado.';
      });
      return;
    }
    setState(() {
      _cargando = false;
      _original = p;
      _verificados = p.materialesVerificados;
      _nombre.text = p.nombre;
      _direccion.text = p.direccion ?? '';
      _telefono.text = p.telefono ?? '';
      _notasHorario.text = p.horarioTexto ?? '';
      _categoria = _categoriasElegibles.contains(p.categoria) || _modoAdmin ? p.categoria : CategoriaPunto.otro;
      _tipos
        ..clear()
        ..addAll(residuosVisibles(p.tipos));
      _ubicacion = p.ubicacion;
      _todoElDia = p.horario.isEmpty;
      if (p.horario.isNotEmpty) {
        _tramos = [
          for (final f in p.horario) _Tramo(dias: {...f.dias}, abre: _aHora(f.abre), cierra: _aHora(f.cierra)),
        ];
      }
    });
  }

  TimeOfDay _aHora(String hhmm) {
    final p = hhmm.split(':');
    return TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1]));
  }

  String _deHora(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  @override
  void dispose() {
    _nombre.dispose();
    _direccion.dispose();
    _telefono.dispose();
    _notasHorario.dispose();
    super.dispose();
  }

  Future<void> _usarMiUbicacion() async {
    final pos = await context.read<MapaEstado>().ubicar();
    if (!mounted) return;
    if (pos == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No pudimos obtener tu ubicación. Toca el mapa para marcar el lugar.')),
      );
      return;
    }
    setState(() => _ubicacion = pos);
    _mapa.move(pos, 17);
  }

  Future<void> _guardar() async {
    setState(() => _error = null);
    if (!_form.currentState!.validate()) return;
    if (_tipos.isEmpty) {
      setState(() => _error = 'Elige al menos un material que recibe el punto.');
      return;
    }
    if (_ubicacion == null) {
      setState(() => _error = 'Marca la ubicación tocando el mapa o usa tu ubicación.');
      return;
    }
    final franjas = _todoElDia
        ? const <FranjaHorario>[]
        : [
            for (final t in _tramos)
              FranjaHorario(dias: t.dias.toList()..sort(), abre: _deHora(t.abre), cierra: _deHora(t.cierra)),
          ];
    final errorHorario = errorFranjas(franjas);
    if (errorHorario != null) {
      setState(() => _error = errorHorario);
      return;
    }
    final uid = context.read<SesionEstado>().uid!;
    final tipos = {..._tipos, if (_tipos.contains(TipoResiduo.papel)) TipoResiduo.carton};
    final punto = PuntoReciclaje(
      id: widget.idPunto ?? '',
      nombre: _nombre.text.trim(),
      categoria: _categoria,
      ubicacion: _ubicacion!,
      tipos: tipos,
      direccion: _direccion.text.trim().isEmpty ? null : _direccion.text.trim(),
      telefono: _telefono.text.trim().isEmpty ? null : _telefono.text.trim(),
      horario: franjas,
      horarioTexto: _notasHorario.text.trim().isEmpty ? null : _notasHorario.text.trim(),
      fuente: _modoAdmin ? _original!.fuente : FuentePunto.usuario,
      estado: _modoAdmin ? _original!.estado : EstadoPunto.pendiente,
      creadoPor: _modoAdmin ? _original!.creadoPor : uid,
      materialesVerificados: _modoAdmin ? _verificados : true,
      zona: _original?.zona,
      macrodistrito: _original?.macrodistrito,
    );
    setState(() => _guardando = true);
    try {
      if (_modoAdmin) {
        await PuntosFirestore.guardarComoAdmin(punto, uid);
      } else {
        await PuntosFirestore.guardarDeUsuario(punto, nuevo: _nuevo);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _modoAdmin
                ? 'Cambios guardados y publicados.'
                : _nuevo
                ? 'Punto enviado. Aparecerá en el mapa cuando un administrador lo apruebe.'
                : 'Cambios guardados. El punto vuelve a revisión antes de publicarse.',
          ),
        ),
      );
      volverOIrAlMapa(context);
    } catch (_) {
      if (mounted) setState(() => _error = 'No se pudo guardar. Revisa tu conexión e intenta de nuevo.');
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final textos = Theme.of(context).textTheme;
    final estado = context.watch<MapaEstado>();
    const nombresDias = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

    Widget titulo(String t) => Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 10),
      child: Text(t, style: textos.titleMedium),
    );

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => volverOIrAlMapa(context),
          tooltip: 'Volver',
          icon: const Icon(IconosRegular.x),
        ),
        title: Text(_nuevo ? 'Registrar un punto' : 'Editar punto'),
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Form(
                  key: _form,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                    children: [
                      Text(
                        _modoAdmin
                            ? 'Editas como administrador: los cambios se publican al guardar.'
                            : 'Los puntos nuevos pasan por revisión antes de aparecer en el mapa.',
                        style: textos.bodyMedium?.copyWith(color: c.textoSuave),
                      ),
                      titulo('Datos del lugar'),
                      TextFormField(
                        controller: _nombre,
                        textCapitalization: TextCapitalization.sentences,
                        maxLength: 80,
                        decoration: const InputDecoration(
                          labelText: 'Nombre',
                          hintText: 'Ej.: Centro de acopio Villa Fátima',
                        ),
                        validator: (v) =>
                            (v ?? '').trim().length < 3 ? 'Escribe un nombre de al menos 3 letras.' : null,
                      ),
                      const SizedBox(height: 4),
                      DropdownButtonFormField<CategoriaPunto>(
                        initialValue: _categoria,
                        decoration: const InputDecoration(labelText: 'Tipo de punto'),
                        items: [
                          for (final cat in _modoAdmin ? CategoriaPunto.values : _categoriasElegibles)
                            DropdownMenuItem(value: cat, child: Text(cat.nombre)),
                        ],
                        onChanged: (v) => setState(() => _categoria = v ?? CategoriaPunto.otro),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _direccion,
                        maxLength: 160,
                        decoration: const InputDecoration(labelText: 'Dirección o referencia (opcional)'),
                      ),
                      TextFormField(
                        controller: _telefono,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(labelText: 'Teléfono de contacto (opcional)'),
                      ),
                      titulo('Qué recibe'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final t in _tiposElegibles)
                            FilterChip(
                              selected: _tipos.contains(t),
                              showCheckmark: false,
                              avatar: IconoResiduo(t, tamano: 22),
                              label: Text(t.nombre),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              side: BorderSide(
                                color: _tipos.contains(t) ? c.texto : c.linea,
                                width: _tipos.contains(t) ? 2 : 1,
                              ),
                              backgroundColor: c.superficie,
                              selectedColor: c.tinte,
                              onSelected: (s) => setState(() => s ? _tipos.add(t) : _tipos.remove(t)),
                            ),
                        ],
                      ),
                      if (_modoAdmin)
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          value: _verificados,
                          onChanged: (v) => setState(() => _verificados = v),
                          title: Text('Materiales confirmados', style: textos.titleSmall),
                          subtitle: Text(
                            'Apágalo si los materiales son supuestos; la app avisa que revisen la etiqueta.',
                            style: textos.bodySmall,
                          ),
                        ),
                      titulo('Horario de atención'),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _todoElDia,
                        onChanged: (v) => setState(() => _todoElDia = v),
                        title: Text('Disponible todo el día', style: textos.titleSmall),
                        subtitle: Text('Por ejemplo, un contenedor en la calle', style: textos.bodySmall),
                      ),
                      if (!_todoElDia) ...[
                        for (final (i, tramo) in _tramos.indexed) ...[
                          if (_tramos.length > 1)
                            Row(
                              children: [
                                Expanded(child: Text('Tramo ${i + 1}', style: textos.labelLarge)),
                                IconButton(
                                  onPressed: () => setState(() => _tramos = [..._tramos]..removeAt(i)),
                                  tooltip: 'Quitar tramo ${i + 1}',
                                  icon: Icon(IconosRegular.trash, color: c.textoSuave),
                                ),
                              ],
                            )
                          else
                            const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            children: [
                              for (var d = 1; d <= 7; d++)
                                FilterChip(
                                  label: Text(nombresDias[d - 1]),
                                  selected: tramo.dias.contains(d),
                                  showCheckmark: false,
                                  selectedColor: c.tinte,
                                  onSelected: (s) => setState(() => s ? tramo.dias.add(d) : tramo.dias.remove(d)),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () async {
                                    final t = await showTimePicker(
                                      context: context,
                                      initialTime: tramo.abre,
                                      helpText: 'Hora de apertura',
                                    );
                                    if (t != null) setState(() => tramo.abre = t);
                                  },
                                  child: Text('Abre ${formatoHora(_deHora(tramo.abre))}'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () async {
                                    final t = await showTimePicker(
                                      context: context,
                                      initialTime: tramo.cierra,
                                      helpText: 'Hora de cierre',
                                    );
                                    if (t != null) setState(() => tramo.cierra = t);
                                  },
                                  child: Text('Cierra ${formatoHora(_deHora(tramo.cierra))}'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                        ],
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () => setState(
                              () => _tramos = [
                                ..._tramos,
                                _Tramo(
                                  dias: {..._tramos.last.dias},
                                  abre: const TimeOfDay(hour: 14, minute: 30),
                                  cierra: const TimeOfDay(hour: 18, minute: 30),
                                ),
                              ],
                            ),
                            icon: const Icon(IconosRegular.plus, size: 20),
                            label: const Text('Agregar otro tramo (por ejemplo, la tarde)'),
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _notasHorario,
                        maxLength: 200,
                        decoration: const InputDecoration(
                          labelText: 'Notas del horario (opcional)',
                          hintText: 'Ej.: Cierra feriados',
                        ),
                      ),
                      titulo('Ubicación'),
                      Text('Toca el mapa para marcar el lugar exacto.', style: textos.bodySmall),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: SizedBox(
                          height: 240,
                          child: FlutterMap(
                            mapController: _mapa,
                            options: MapOptions(
                              initialCenter: _ubicacion ?? estado.referencia,
                              initialZoom: 16,
                              onTap: (_, p) => setState(() => _ubicacion = p),
                            ),
                            children: [
                              TileLayer(
                                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                userAgentPackageName: 'com.miciudadlimpia.app',
                              ),
                              if (_ubicacion != null)
                                MarkerLayer(
                                  markers: [
                                    Marker(
                                      point: _ubicacion!,
                                      width: 36,
                                      height: 36,
                                      alignment: Alignment.topCenter,
                                      child: Icon(IconosFill.mapPin, size: 36, color: c.primario),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: _usarMiUbicacion,
                          icon: const Icon(IconosRegular.crosshairSimple, size: 20),
                          label: const Text('Usar mi ubicación'),
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 8),
                        Text(_error!, style: textos.bodyMedium?.copyWith(color: c.error)),
                      ],
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _guardando ? null : _guardar,
                        child: _guardando
                            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                            : Text(_nuevo ? 'Enviar a revisión' : 'Guardar cambios'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

/// Un tramo del horario mientras se edita: días y horas de apertura y cierre.
class _Tramo {
  _Tramo({
    Set<int>? dias,
    this.abre = const TimeOfDay(hour: 8, minute: 0),
    this.cierra = const TimeOfDay(hour: 18, minute: 0),
  }) : dias = dias ?? {1, 2, 3, 4, 5};

  final Set<int> dias;
  TimeOfDay abre;
  TimeOfDay cierra;
}
