# Auditoría de la base recibida

Fuente inicial inspeccionada: archivo `juntos.zip` entregado para este proyecto. Revisión de código actualizada en la rama `feature/android-foundation-menu-world`.

## Contenido encontrado en la base original

- `project.godot`: proyecto Godot 4, renderizador móvil, límite configurado de 60 FPS y resolución base 1280×720.
- `main.tscn`: escena principal 3D que instancia `main.gd`.
- `main.gd`: escenario, menú, dos jugadores, controles táctiles, obstáculos y conexión básica.
- `export_presets.cfg`: preset Android inicial con arquitectura arm64-v8a e Internet habilitado.
- `LEEME.txt` de la fuente original: indica Godot 4.7.2, Android, Wi-Fi local, puerto 7777 y objetivo de 60 FPS.
- `debug.keystore`: venía dentro del ZIP original; se omitió de esta base para no versionar material de firma.

## Cambios de arquitectura en la rama de trabajo

- `scripts/world/world_builder.gd`: construye el escenario y devuelve referencias a puerta, obstáculo, coleccionables y cámara.
- `scripts/player/player_factory.gd`: crea el cuerpo temporal, colisión y animaciones provisionales.
- `scripts/ui/main_menu.gd`: crea un menú adaptable y ayudas táctiles.
- `main.gd`: conserva la orquestación de sesión, entrada, física y reglas, delegando construcción del mundo, jugador y menú.

La extracción es incremental: no se ha sustituido el motor ni se ha borrado el prototipo original.

## Límites y riesgos técnicos conocidos

- La conexión está planteada para Wi-Fi local y dirección IP; no hay salas por código, emparejamiento, relay ni servicio de servidor para jugar desde redes distintas.
- La sincronización actual no debe considerarse multijugador validado: usa RPC no fiable ordenado para posiciones, sin una autoridad de partida completa ni sincronización autoritativa explícita de todos los estados.
- La señal `peer_disconnected` provoca un reinicio de la escena completa. No existe todavía recuperación de sesión ni reconexión conservando el estado.
- Las animaciones Idle, Walk y Jump de esta rama son movimientos provisionales de la cápsula. No son animaciones de un rig humanoide final.
- No hay todavía campaña, selección de niveles, persistencia de progreso, audio ni sistema de minijuegos.
- Se ha añadido un workflow para exportar APK de depuración, pero debe ejecutarse correctamente antes de considerar reproducible la compilación.

## Qué debe verificarse

1. Que el workflow importe el proyecto y exporte el APK con Godot 4.7.2.
2. Que el APK se instale y arranque en Android físico.
3. Que anfitrión y cliente se conecten en dos teléfonos de la misma Wi-Fi.
4. Que ambos vean los mismos jugadores, puertas, interruptores, objetos y resultado.
5. Medir FPS, percentiles de tiempo de frame, memoria y temperatura en sesiones prolongadas.

Esta auditoría de código no equivale a una ejecución en el editor, una prueba de red ni una medición de rendimiento. No se debe declarar superada ninguna de esas pruebas sin evidencia.
