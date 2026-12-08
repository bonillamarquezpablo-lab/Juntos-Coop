# Flujo de trabajo con Claude y ChatGPT/Codex

## Fuente única de verdad

GitHub es la fuente oficial del proyecto. Los archivos `AGENTS.md`, `CLAUDE.md`, `docs/GAME_DESIGN.md`, `docs/ROADMAP.md` y `docs/TECHNICAL_AUDIT.md` mantienen el contexto para que ambos asistentes trabajen con las mismas reglas.

## Reparto recomendado

- **ChatGPT/Codex:** planificar tareas, inspeccionar el repositorio, implementar cambios acotados, revisar errores y preparar cambios versionados.
- **Claude:** implementar una tarea independiente o revisar el diff de una rama/PR, buscando errores de lógica, rendimiento, red y casos límite.
- **Usuario:** decidir el diseño del juego, probar las compilaciones en los teléfonos y aceptar o rechazar los Pull Requests.

Ambos asistentes pueden hacer cualquiera de esas tareas; el reparto es una convención para reducir conflictos, no una limitación técnica.

## Reglas para evitar conflictos

1. Solo una IA modifica una rama a la vez.
2. Nunca pedir a las dos IAs que editen simultáneamente los mismos archivos o la misma rama.
3. Cada función nueva usa una rama con nombre claro, por ejemplo `feat/avatar-customizer`.
4. `main` se mantiene estable; los cambios entran mediante Pull Request.
5. La segunda IA revisa el diff y los criterios de aceptación; no vuelve a reescribirlo entero.
6. No fusionar hasta comprobar el resultado y conservar el APK anterior como referencia.
7. Cada PR indica: objetivo, archivos modificados, pruebas ejecutadas, resultado real en móvil y limitaciones pendientes.

## Plantilla de tarea

- Objetivo concreto:
- Comportamiento esperado:
- Archivos que probablemente se modificarán:
- Qué no debe cambiar:
- Pruebas que deben pasar:
- Dispositivos probados:
- Evidencia (capturas, vídeo, log o APK):

## Prompt inicial para cualquier IA

> Lee `AGENTS.md` y la documentación de `docs/`. Inspecciona la rama actual antes de modificar nada. Trabaja únicamente en esta tarea: [DESCRIBIR TAREA]. No elimines funciones ni reduzcas la calidad o densidad visual como atajo. No cambies de motor ni hagas una reescritura global. Crea una rama, implementa el cambio completo, ejecuta las pruebas disponibles y entrega un resumen verificable. Si no puedes ejecutar Godot o probar en dos móviles, dilo claramente. No fusiones el Pull Request.
