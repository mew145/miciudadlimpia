import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../comun/componentes.dart';
import '../../core/iconos.dart';
import '../../core/tema/colores.dart';
import '../../data/firestore_repos.dart';
import '../../data/modelos.dart';
import '../../estado/mapa_estado.dart';
import '../../estado/sesion.dart';

class PantallaReportar extends StatefulWidget {
  const PantallaReportar({super.key, this.idPunto, this.idBasurero});
  final String? idPunto;

  /// Posición del basurero en los datos municipales (reporte desde su detalle).
  final int? idBasurero;

  @override
  State<PantallaReportar> createState() => _PantallaReportarState();
}

class _PantallaReportarState extends State<PantallaReportar> {
  TipoReporte _tipo = TipoReporte.contenedorLleno;

  /// "Basurero 3,2 m³, Sopocachi" o null si el reporte no es de un basurero.
  String? _nombreBasurero(Contenedor? b) => b == null
      ? null
      : [
          'Basurero',
          if (b.capacidad != null) ' ${b.capacidad}',
          if (b.zona != null && b.zona!.isNotEmpty) ', ${b.zona}',
        ].join();
  final _descripcion = TextEditingController();
  bool _enviando = false;
  String? _error;

  @override
  void dispose() {
    _descripcion.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    final estado = context.read<MapaEstado>();
    final punto = estado.puntos.where((p) => p.id == widget.idPunto).firstOrNull;
    final basurero = widget.idBasurero == null ? null : estado.contenedor(widget.idBasurero!);
    var ubicacion = basurero?.ubicacion ?? punto?.ubicacion ?? estado.ubicacion;
    setState(() {
      _enviando = true;
      _error = null;
    });
    ubicacion ??= await estado.ubicar();
    if (!mounted) return;
    if (ubicacion == null) {
      setState(() {
        _enviando = false;
        _error = 'Necesitamos tu ubicación para saber dónde está el problema. Activa la ubicación o reporta desde el detalle de un punto.';
      });
      return;
    }
    try {
      await ReportesFirestore.crear(
        uid: context.read<SesionEstado>().uid!,
        tipo: _tipo,
        descripcion: _descripcion.text,
        ubicacion: ubicacion,
        punto: punto,
        idContenedor: basurero == null ? null : widget.idBasurero,
        nombreLugar: _nombreBasurero(basurero),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Reporte enviado. Gracias por avisar.')));
      volverOIrAlMapa(context);
    } catch (_) {
      if (mounted) setState(() => _error = 'No se pudo enviar. Revisa tu conexión e intenta de nuevo.');
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final textos = Theme.of(context).textTheme;
    final estado = context.watch<MapaEstado>();
    final punto = estado.puntos.where((p) => p.id == widget.idPunto).firstOrNull;
    final basurero = widget.idBasurero == null ? null : estado.contenedor(widget.idBasurero!);
    final sobre = _nombreBasurero(basurero) ?? punto?.nombre;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => volverOIrAlMapa(context),
          tooltip: 'Volver',
          icon: const Icon(IconosRegular.x),
        ),
        title: const Text('Reportar un problema'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
            children: [
              Text(
                sobre != null ? 'Sobre: $sobre' : 'El reporte se envía con tu ubicación actual. Si el problema es en un punto del mapa, repórtalo desde su detalle.',
                style: textos.bodyLarge?.copyWith(color: c.textoSuave),
              ),
              const SizedBox(height: 16),
              RadioGroup<TipoReporte>(
                groupValue: _tipo,
                onChanged: (v) => setState(() => _tipo = v ?? TipoReporte.otro),
                child: Column(
                  children: [
                    for (final t in TipoReporte.values)
                      RadioListTile<TipoReporte>(
                        value: t,
                        contentPadding: EdgeInsets.zero,
                        title: Text(t.nombre, style: textos.titleSmall),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _descripcion,
                maxLength: 500,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Detalles (opcional)',
                  hintText: 'Ej.: El contenedor de vidrio está lleno desde el lunes',
                  alignLabelWithHint: true,
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!, style: textos.bodyMedium?.copyWith(color: c.error)),
              ],
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _enviando ? null : _enviar,
                child: _enviando
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                    : const Text('Enviar reporte'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
