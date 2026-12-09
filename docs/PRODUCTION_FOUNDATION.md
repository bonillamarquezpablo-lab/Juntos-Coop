# Base de producción y sistemas de Juntos

## Diagnóstico honesto del estado actual

Esta rama parte de una demo técnica corta, no de un juego de producción. El escenario se construye principalmente con primitivas geométricas y materiales generados por código. El repositorio no contiene todavía un paquete de arte PBR, modelos de personajes GLB, clips de animación profesionales ni recursos de audio de juego. Hay un único recorrido de prueba; no una campaña.

El transporte online y el servidor de una sala están implementados y se prueban en localhost mediante CI, pero no existe servicio público desplegado. La telemetría actual es básica y no equivale a un perfil térmico/CPU/GPU de producción.

## Inventario de sistemas

| Sistema | Estado real | Requisito para producción |
|---|---|---|
| Perfil local | Base ConfigFile existente | Migraciones, validación, backup y guardado seguro |
| Progreso de nivel | Parcial; checkpoints y continuación conectados en esta rama | Estado por nivel, desbloqueos, recompensas y recuperación tras cierre |
| Checkpoints | Zonas físicas; integración y réplica en esta rama | Autoridad de sesión, persistencia y respawn determinista |
| Objetivos | Tracker inicial para puerta, recuerdos y meta, conectado a eventos y snapshots | Objetivos declarativos por nivel, ramas, recompensas y objetivos secundarios |
| Cooperativo | LAN y WebSocket de una sala | Lobby, invitaciones, reconexión y servidor público |
| Personajes | Rig geométrico provisional | GLB humanoide, Skeleton3D, retarget, IK y cosméticos |
| Inventario | Servicio inicial con catálogo y stacks; fragmentos de memoria conectados al progreso guardado. Hierbas y llaves aún no se usan | Capacidad, equipamiento, consumibles funcionales, recompensas y UI de inventario |
| Audio | No hay sistema de audio de juego | Buses, música, SFX, mezcla, eventos y opciones |
| UI/UX | Menú y HUD técnicos | Navegación, tutorial, opciones, resultados y accesibilidad |
| Niveles | Un recorrido de prueba | Catálogo, escenas modulares, desbloqueo y streaming |
| Rendimiento | FPS/frame time y contadores básicos | CPU/GPU, memoria, temperatura, carga y trazas reproducibles |

## Arquitectura objetivo

- GameFlow: estados Boot, Frontend, Loading, Lobby, Playing, Paused, Results y Error.
- ProfileService: identidad local, ajustes, desbloqueos y migraciones de perfil.
- SaveService: serialización versionada, escritura segura y recuperación.
- LevelService: catálogo de niveles, requisitos, carga y descarga.
- ObjectiveSystem: objetivos declarativos con condiciones, progreso y eventos.
- CheckpointSystem: activación validada, posición segura, persistencia y reaparición.
- InventoryService: definición de objetos, stacks, equipamiento y recompensas.
- CharacterService: selección, configuración, recursos y adaptadores de Skeleton3D.
- AudioService: buses, snapshots, eventos, mezcla y opciones.
- SessionService: lobby, invitaciones, autoridad, sincronización y reconexión.
- PerformanceService: telemetría CPU/GPU, memoria, carga y presupuesto por dispositivo.

Los servicios deben tener contratos claros y evitar dependencias circulares con GameManager. GameManager coordina el flujo; no debe ser dueño de todos los subsistemas.

## Dirección visual: realismo con presupuesto móvil

No se puede obtener fotorrealismo de las primitivas actuales solo retocando iluminación. La producción visual requiere:

1. Entorno: terreno modular, rocas, árboles, raíces, hierba, agua, props y arquitectura con escala y siluetas coherentes.
2. Materiales PBR: base color, normal, roughness, metallic y mapas adicionales solo cuando aporten valor.
3. Iluminación: sky/HDRI, luz direccional calibrada, rebotes y oclusión ambiental compatibles con Mobile y sombras planificadas.
4. Personajes: modelos humanos de topología limpia, skinning correcto, materiales, ojos/rostros, ropa y accesorios.
5. Animación: Idle, Walk, Run, Start, Stop, Turn, Jump, Fall y Land; transiciones coherentes y IK de pies según superficie.
6. Postprocesado: exposición, tonemapping y antialiasing medidos en dispositivos, sin añadir efectos caros por defecto.

Cada recurso debe tener licencia y procedencia registradas, escalas consistentes, texturas comprimidas y variantes LOD. No se debe declarar una escena fotorrealista hasta tener capturas comparables en un dispositivo real.

## Rendimiento sin degradación visual

- Presupuestar CPU y GPU por escena, no solo FPS medio.
- Registrar frame time P50/P95/P99, máximos, draw calls, primitivas, memoria, tiempo de carga y temperatura.
- Medir en teléfonos objetivo y durante sesiones de al menos 15 minutos.
- Usar instancing, batching, occlusion/frustum culling, LOD geométrico/material y streaming de recursos según distancia.
- Compartir materiales y texturas, evitar nodos y asignaciones por frame y separar actualización visual de física.
- Usar resolución dinámica solo si el perfil demuestra que el cuello es GPU-bound y la política conserva el nivel de calidad aprobado.
- Mantener el perfil de calidad completo; los dispositivos de menor capacidad requieren escalado selectivo de coste, no eliminar contenido o mecánicas.

## Hitos y criterios de aceptación

### Hito 1 — Vertical slice jugable
Menú, nueva partida/continuar, tutorial, objetivos, checkpoints, coleccionables persistentes, derrota/reaparición, final de nivel y resultados. Guardado probado después de cerrar y volver a abrir.

### Hito 2 — Cooperativo real
Lobby/invitación, reconexión, autoridad del servidor, réplica de objetivos/checkpoints/inventario y pruebas en dos Android físicos y dos redes distintas.

### Hito 3 — Producción visual
Paquete de arte con licencia, personaje GLB, retargeting, entorno modular PBR, iluminación y capturas verificadas en móviles.

### Hito 4 — Rendimiento
Matriz de dispositivos, sesiones térmicas, perfiles CPU/GPU, carga inicial y estabilidad. Ninguna afirmación de 60 FPS sin datos.

### Hito 5 — Juego completo
Campaña con varios niveles, progresión/desbloqueos, inventario/recompensas, audio, opciones, accesibilidad, tutoriales, minijuegos y flujo de publicación.

## Regla de entrega

Una función solo se marca como terminada cuando está conectada al flujo real, tiene pruebas de regresión, se valida en el dispositivo objetivo y sus límites quedan documentados. Un nodo en la escena o una prueba aislada no cuentan como sistema terminado.