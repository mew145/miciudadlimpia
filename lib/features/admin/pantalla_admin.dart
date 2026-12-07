import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/iconos.dart';
import '../../core/residuos.dart';
import '../../core/tema/colores.dart';
import '../../data/firestore_repos.dart';
import '../../data/modelos.dart';
import '../../data/repositorios.dart';
import '../../estado/sesion.dart';
import '../comun/componentes.dart';

class PantallaAdmin extends StatelessWidget {
  const PantallaAdmin({super.key});

  @override
  Widget build(BuildContext context) {
    final sesion = context.watch<SesionEstado>();
    if (!sesion.esAdmin) {
      return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            onPressed: () => volverOIrAlMapa(context),
            tooltip: 'Volver',
            icon: const Icon(IconosRegular.caretLeft),
          ),
        ),
        body: const Padding(padding: EdgeInsets.all(20), child: Text('Esta sección es solo para administradores.')),
      );
    }
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            onPressed: () => volverOIrAlMapa(context),
            tooltip: 'Volver',
            icon: const Icon(IconosRegular.caretLeft),
          ),
          title: const Text('Administración'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Por revisar'),
              Tab(text: 'Reportes'),
              Tab(text: 'Datos'),
            ],
          ),
        ),
        body: const TabBarView(children: [_Pendientes(), _Reportes(), _Datos()]),
      ),
    );
  }
}

void _avisar(BuildContext context, String texto) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));

class _Pendientes extends StatelessWidget {
  const _Pendientes();

  Future<void> _rechazar(BuildContext context, PuntoReciclaje p, String adminUid) async {
    final motivo = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rechazar punto'),
        content: TextField(
          controller: motivo,
          autofocus: true,
          maxLength: 160,
          decoration: const InputDecoration(labelText: 'Motivo (lo verá quien lo registró)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Rechazar')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await PuntosFirestore.rechazar(
        p.id,
        adminUid,
        motivo.text.trim().isEmpty ? 'Datos incompletos o incorrectos.' : motivo.text.trim(),
      );
      if (context.mounted) _avisar(context, 'Punto rechazado.');
    } catch (_) {
      if (context.mounted) _avisar(context, 'No se pudo rechazar. Revisa tu conexión.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final textos = Theme.of(context).textTheme;
    final adminUid = context.read<SesionEstado>().uid!;
    return StreamBuilder<List<PuntoReciclaje>>(
      stream: PuntosFirestore.pendientes(),
      builder: (context, snap) {
        if (snap.hasError) {
          return const Padding(padding: EdgeInsets.all(20), child: Text('No se pudo cargar la lista.'));
        }
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        final lista = snap.data!;
        if (lista.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Text('No hay puntos por revisar.', style: textos.bodyLarge?.copyWith(color: c.textoSuave)),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: lista.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final p = lista[i];
            return Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: c.superficie, borderRadius: BorderRadius.circular(16)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.nombre, style: textos.titleSmall),
                  const SizedBox(height: 4),
                  Text([p.categoria.nombre, if (p.direccion != null) p.direccion!].join(', '), style: textos.bodySmall),
                  const SizedBox(height: 8),
                  PilaResiduos(residuosVisibles(p.tipos), tamano: 24),
                  const SizedBox(height: 6),
                  Text(
                    '${p.ubicacion.latitude.toStringAsFixed(5)}, ${p.ubicacion.longitude.toStringAsFixed(5)}',
                    style: textos.bodySmall,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () async {
                            try {
                              await PuntosFirestore.aprobar(p.id, adminUid);
                              if (context.mounted) _avisar(context, 'Punto aprobado. Ya aparece en el mapa.');
                            } catch (_) {
                              if (context.mounted) _avisar(context, 'No se pudo aprobar. Revisa tu conexión.');
                            }
                          },
                          icon: const Icon(IconosRegular.check, size: 20),
                          label: const Text('Aprobar'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _rechazar(context, p, adminUid),
                          child: const Text('Rechazar'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _Reportes extends StatelessWidget {
  const _Reportes();

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final textos = Theme.of(context).textTheme;
    final adminUid = context.read<SesionEstado>().uid!;
    return StreamBuilder<List<Reporte>>(
      stream: ReportesFirestore.abiertos(),
      builder: (context, snap) {
        if (snap.hasError) {
          return const Padding(padding: EdgeInsets.all(20), child: Text('No se pudo cargar la lista.'));
        }
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        final lista = snap.data!;
        if (lista.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Text('No hay reportes abiertos.', style: textos.bodyLarge?.copyWith(color: c.textoSuave)),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: lista.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final r = lista[i];
            return Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: c.superficie, borderRadius: BorderRadius.circular(16)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(r.tipo.nombre, style: textos.titleSmall),
                  if (r.nombrePunto != null) Text(r.nombrePunto!, style: textos.bodySmall),
                  if (r.descripcion.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(r.descripcion, style: textos.bodyMedium),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    '${r.ubicacion.latitude.toStringAsFixed(5)}, ${r.ubicacion.longitude.toStringAsFixed(5)}'
                    '${r.creadoEn == null ? '' : ', ${r.creadoEn!.day}/${r.creadoEn!.month}/${r.creadoEn!.year}'}',
                    style: textos.bodySmall,
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () async {
                        try {
                          await ReportesFirestore.resolver(r.id, adminUid);
                          if (context.mounted) _avisar(context, 'Reporte marcado como resuelto.');
                        } catch (_) {
                          if (context.mounted) _avisar(context, 'No se pudo actualizar. Revisa tu conexión.');
                        }
                      },
                      icon: const Icon(IconosRegular.check, size: 18),
                      label: const Text('Marcar como resuelto'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _Datos extends StatefulWidget {
  const _Datos();

  @override
  State<_Datos> createState() => _DatosState();
}

class _DatosState extends State<_Datos> {
  bool _cargando = false;

  Future<void> _importar() async {
    final puntos = await PuntosDesdeAssets.leer(rootBundle);
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cargar puntos municipales'),
        content: Text(
          'Se cargarán ${puntos.length} puntos del GAMLP (Punto Verde, islas verdes y contenedores diferenciados). '
          'Si ya existen, se actualizan sin duplicarse. Los cambios que hiciste a mano en esos puntos se reemplazan.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Cargar')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _cargando = true);
    try {
      final n = await PuntosFirestore.importarMunicipales(puntos);
      if (mounted) _avisar(context, '$n puntos municipales cargados.');
    } catch (e) {
      if (mounted) _avisar(context, 'No se pudo cargar: $e');
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final c = context.colores;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Puntos municipales', style: textos.titleMedium),
        const SizedBox(height: 8),
        Text(
          'Copia a la base de datos los puntos de reciclaje del GAMLP que vienen con la app. Hazlo una vez al '
          'empezar y cada vez que actualices los datos con tool/descargar_datos_gamlp.dart.',
          style: textos.bodyMedium?.copyWith(color: c.textoSuave),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _cargando ? null : _importar,
          icon: _cargando
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(IconosRegular.uploadSimple, size: 20),
          label: const Text('Cargar puntos municipales'),
        ),
      ],
    );
  }
}
