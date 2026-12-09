# Hoja de ruta de Juntos — producción

## Hito 0 — Base técnica reproducible
- Proyecto Godot 4.7.x, CI de importación/pruebas/exportación Android.
- Práctica, LAN experimental, transporte WebSocket probado en localhost.
- Métricas iniciales y controles táctiles.

Salida: APK de desarrollo; no es una publicación comercial.

## Hito 1 — Vertical slice de juego real
- Flujo de estados, tutorial y objetivos.
- Nueva partida/continuar, guardado de progreso, checkpoints, reaparición y coleccionables persistentes.
- Resultados con tiempo, marca personal y recompensas.
- Pruebas de cierre/reapertura y recuperación de estado.

## Hito 2 — Cooperativo de producción
- Lobby e invitaciones.
- Autoridad de sesión, reconexión y recuperación de estado.
- Objetivos, checkpoints, objetos y resultados sincronizados.
- Validación en dos Android físicos y redes distintas.

## Hito 3 — Arte y animación de producción
- Personajes GLB con Skeleton3D, skinning y clips profesionales.
- Entorno modular con recursos de procedencia/licencia registrada.
- Materiales PBR, iluminación calibrada, vegetación, rocas, agua y props.
- IK y locomoción adaptada al terreno.
- Capturas de referencia desde dispositivos reales.

## Hito 4 — Rendimiento móvil medido
- Presupuestos CPU/GPU, P50/P95/P99, memoria, temperatura y carga.
- Instancing, LOD, culling, streaming y perfiles por hardware.
- Pruebas térmicas de 15 minutos en móviles objetivo.
- No reducir contenido ni calidad aprobada para ocultar cuellos de botella.

## Hito 5 — Juego completo
- Campaña de varios niveles y progresión.
- Inventario, equipamiento, recompensas y personalización.
- Audio, opciones, accesibilidad, tutoriales y localización.
- Minijuegos, logros y flujo de publicación.
- Backend público con monitorización y operación.

Los hitos no se declaran completos por compilar. Cada uno exige pruebas funcionales y validación en dispositivos.