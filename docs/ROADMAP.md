# Hoja de ruta de Juntos

## Hito 0.4 — Primera base de juego persistente
Implementado en esta rama:
- Perfil local y configuración persistente.
- Nueva partida y continuar partida.
- Checkpoints físicos, guardado de posición y reaparición tras caída.
- Recuerdos persistentes, cronómetro, mejor tiempo y rango de finalización.
- Ajustes persistentes de movimiento y cámara.
- Puerta/pulsadores cooperativos, obstáculo físico y zona real de meta.
- Pruebas automáticas de los nuevos ciclos de progreso.

## Hito 0.5 — Vertical slice de producción
- Diseñar y terminar un nivel completo con tutorial contextual, curva de dificultad, checkpoints y resultado.
- Añadir audio de interfaz, movimiento, ambiente, interacción y resultado; incluir controles de volumen.
- Añadir sistema de interacción reutilizable (mirar/acercarse/interactuar) y objetivos de nivel data-driven.
- Añadir catálogo de niveles y guardado por ID antes de crear una campaña.
- Validar todo el recorrido en dos móviles reales y en práctica individual.

## Hito 0.6 — Personajes y mundo de producción
- Integrar personajes GLB humanoides con Skeleton3D, skinning correcto y clips reales.
- Retargeting de Idle, Walk, Run, Start, Stop, Turn, Jump, Fall, Land, Interact y celebración.
- Integrar entorno modular y materiales PBR (base color, normal, roughness, AO y metallic cuando proceda).
- Añadir vegetación con LOD, colisiones simplificadas, sombras y niebla ajustadas al renderizador Mobile.
- Crear pipeline de importación y validación de recursos. No sustituir recursos de producción con más geometría procedural.

## Hito 0.7 — Multijugador real y robustez
- Desplegar servidor online público con dominio y TLS.
- Probar LAN y online con dos Android físicos, redes distintas y reconexión.
- Persistir progreso de sesión de forma coherente entre autoridad y cliente.
- Añadir lobby/múltiples salas solo cuando el servidor de una sala sea estable.

## Hito 0.8 — Ampliación del juego
- Catálogo de niveles y progresión de campaña.
- Sistema de logros y recompensas.
- Personalización de avatar sobre un rig común.
- Minijuegos cooperativos y retos temporizados.

## Criterios de calidad y publicación
- No declarar realismo visual sin modelos, materiales y animaciones de producción.
- Medir CPU/GPU, P50/P95 de frame time, memoria, temperatura y consumo en 15 minutos.
- Objetivo de 60 FPS en dispositivos compatibles y modo estable de 30 FPS en hardware limitado, sin reducir automáticamente la calidad antes de perfilar.
- No fusionar a `main` ni publicar una versión como estable hasta que CI y pruebas físicas cubran el flujo completo.


La matriz completa de sistemas, activos de arte y criterios de aceptación está en docs/PRODUCTION_FOUNDATION.md.
