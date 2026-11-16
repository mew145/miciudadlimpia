# Registro de avance — plan: C:\Users\yurij\.claude\plans\informe-reciclaje-apa6-pdf-tio-necesito-wondrous-valley.md

Rama de trabajo: `desarrollo`. Maqueta aprobada: https://claude.ai/artifact/8ye2rGSijAdbYuPBQZyrHC

## Fase 1 — Proyecto
- Proyecto Flutter (android, web) creado, git iniciado.
- Ruling: el plan no tiene briefs por tarea; se ejecuta por fases con TDD en la lógica — costo si está mal: menos trazabilidad por tarea.

## Fase 2 — Datos GAMLP
- `tool/descargar_datos_gamlp.dart` genera `assets/data/{contenedores,rutas,zonas}.json` y `tool/datos/puntos_gamlp.json`.
- Ruling: JSON compacto propio en vez de GeoJSON — menos peso y parseo directo — costo si está mal: escribir un exportador si se necesita GeoJSON.
- Ruling: se usan dos capas de rutas: `rutas_recoleccion_basura_selec` (19 rutas con nombre/código) y `rutas_recoleccion_basura_lpl` (504 tramos sin nombre, agrupados por servicio+turno) — la selección sola cubre poca ciudad — costo si está mal: rutas superpuestas en el mapa.
- Ruling: materiales de islas verdes (plástico, papel, cartón, vidrio, metal) y contenedores diferenciados (plástico, papel, cartón) son supuestos, marcados `materialesVerificados: false` y editables por admin — la capa no los trae — costo si está mal: información incorrecta hasta que el admin la corrija.
- Ruling: script de descarga en Dart (no Node) para que el proyecto use un solo lenguaje.
