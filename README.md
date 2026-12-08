# Juntos

Juntos es una aventura cooperativa 3D para dos personas, con Android como primera plataforma. Esta rama construye una base jugable de prueba: menú, práctica individual, partida local por Wi-Fi, escenario corto, puzle de dos pulsadores, obstáculos, coleccionables y HUD táctil.

## Estado real de esta rama

Se ha dividido el prototipo en módulos de juego, red, mundo, jugador e interfaz. El avatar es provisional y se ha creado para probar controles y sincronización; los personajes finales se incorporarán más adelante.

**Importante:** el APK se considera disponible solo cuando el workflow de GitHub Actions termine correctamente y publique el artefacto `Juntos-Android-debug`. No se afirma todavía que la compilación haya pasado ni que el juego esté probado en dos móviles.

## Abrir el proyecto

1. Instala Godot 4.7.2 Standard.
2. Descarga o clona esta rama y abre `project.godot`.
3. Ejecuta `scenes/main.tscn`.

## Estructura

- `scenes/main.tscn`: escena de entrada.
- `scenes/player/player_avatar.tscn`: avatar temporal.
- `scripts/game/game_manager.gd`: ciclo de partida, cámara, spawner y objetivos.
- `scripts/core/network_session.gd`: anfitrión/unirse por ENet en LAN (UDP 7777).
- `scripts/player/player_avatar.gd`: movimiento, salto, autoridad local y animaciones temporales.
- `scripts/world/world_builder.gd`: escenario y lógica de puerta/pulsadores/coleccionables.
- `scripts/ui`: menú, HUD táctil y joystick virtual.
- `main.gd`: prototipo monolítico anterior, conservado como referencia; no es la escena de arranque.
- `.github/workflows/android-debug.yml`: importación, smoke test headless y exportación/subida del APK de depuración.

## Controles

- Android: joystick virtual a la izquierda y botón SALTAR a la derecha.
- PC: flechas o WASD; espacio para saltar.
- Botón II: pausa y vuelta al menú.

## Modo de prueba

- Práctica: permite recorrer el nivel sin el requisito de abrir la puerta con otra persona.
- Crear partida local: muestra las direcciones IPv4 del teléfono anfitrión.
- Unirse: introduce la IP del anfitrión. Ambos teléfonos deben estar inicialmente en la misma Wi-Fi y permitir tráfico local.
- Cooperativo: dos jugadores distintos deben permanecer a la vez en los dos pulsadores; el anfitrión procesa puerta, recuerdos y victoria.

La sesión LAN inicial es experimental. No incluye salas por código, relay, matchmaking ni Internet/NAT traversal. Desconexión/reconexión necesita validación en teléfonos.

## Compilación Android

El workflow se ejecuta en Pull Requests hacia `main` y manualmente desde Actions. Si termina correctamente, descarga el artefacto `Juntos-Android-debug`. Es un APK de depuración, no una versión de publicación para Google Play.

No se incluyen keystores, contraseñas ni tokens. No subas esos archivos al repositorio.

## Rendimiento

Objetivo de diseño: 60 FPS en móviles compatibles. No se declaran FPS reales hasta medir tiempo de frame, memoria y temperatura en móviles. La compilación correcta no demuestra el rendimiento.

## Próximos hitos

1. Conseguir que CI importe, pruebe y exporte el APK.
2. Probar LAN entre dos Android reales y corregir los fallos detectados.
3. Medir en gama media y baja y optimizar a partir de perfiles.
4. Añadir checkpoints, tutorial, audio, opciones y niveles.
5. Sustituir avatar temporal por personajes definitivos al estabilizar la base.
