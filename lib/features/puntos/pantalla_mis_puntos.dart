import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/iconos.dart';
import '../../core/tema/colores.dart';
import '../../data/firestore_repos.dart';
import '../../data/modelos.dart';
import '../../estado/sesion.dart';
import '../comun/componentes.dart';

class PantallaMisPuntos extends StatelessWidget {
  const PantallaMisPuntos({super.key});

  @override
  Widget build(BuildContext context) {
    final sesion = context.watch<SesionEstado>();
    final c = context.colores;
    final textos = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => volverOIrAlMapa(context),
          tooltip: 'Volver',
          icon: const Icon(IconosRegular.caretLeft),
        ),
        title: const Text('Mis puntos'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/punto-nuevo'),
        icon: const Icon(IconosRegular.plus),
        label: const Text('Registrar punto'),
      ),
      body: StreamBuilder<List<PuntoReciclaje>>(
        stream: PuntosFirestore.deUsuario(sesion.uid!),
        builder: (context, snap) {
          if (snap.hasError) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Sin conexión. No pudimos cargar tus puntos; intenta de nuevo en un momento.',
                style: textos.bodyLarge,
              ),
            );
          }
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final puntos = snap.data!;
          if (puntos.isEmpty) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Todavía no registraste puntos. Si conoces un lugar que recibe reciclables y no está en el mapa, regístralo: lo revisamos y aparece para todos.',
                style: textos.bodyLarge?.copyWith(color: c.textoSuave),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            itemCount: puntos.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, i) => _TarjetaMiPunto(punto: puntos[i]),
          );
        },
      ),
    );
  }
}

class _TarjetaMiPunto extends StatelessWidget {
  const _TarjetaMiPunto({required this.punto});
  final PuntoReciclaje punto;

  Future<void> _eliminar(BuildContext context) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Eliminar este punto?'),
        content: Text('"${punto.nombre}" dejará de aparecer en el mapa. No se puede deshacer.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Eliminar')),
        ],
      ),
    );
    if (confirmar != true) return;
    try {
      await PuntosFirestore.eliminar(punto.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Punto eliminado.')));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('No se pudo eliminar. Revisa tu conexión.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final textos = Theme.of(context).textTheme;
    final (etiqueta, color) = switch (punto.estado) {
      EstadoPunto.pendiente => ('En revisión', c.aviso),
      EstadoPunto.aprobado => ('Publicado en el mapa', c.abierto),
      EstadoPunto.rechazado => ('No aprobado', c.error),
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: c.superficie, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconoCategoria(punto),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(punto.nombre, style: textos.titleSmall),
                    const SizedBox(height: 2),
                    Text(etiqueta, style: textos.labelMedium?.copyWith(color: color)),
                  ],
                ),
              ),
            ],
          ),
          if (punto.estado == EstadoPunto.rechazado && (punto.motivoRechazo ?? '').isNotEmpty) ...[
            const SizedBox(height: 10),
            Text('Motivo: ${punto.motivoRechazo}', style: textos.bodyMedium),
          ],
          if (punto.estado == EstadoPunto.pendiente) ...[
            const SizedBox(height: 10),
            Text('Un administrador lo revisará pronto. Mientras tanto solo tú lo ves.', style: textos.bodySmall),
          ],
          const SizedBox(height: 6),
          Row(
            children: [
              TextButton.icon(
                onPressed: () => context.push('/editar/${punto.id}'),
                icon: const Icon(IconosRegular.pencilSimple, size: 18),
                label: const Text('Editar'),
              ),
              TextButton.icon(
                onPressed: () => _eliminar(context),
                icon: Icon(IconosRegular.trash, size: 18, color: c.error),
                label: Text('Eliminar', style: TextStyle(color: c.error)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
