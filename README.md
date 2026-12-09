# Juntos

Juntos es una aventura cooperativa 3D para dos personas, con Android como primera plataforma. El objetivo es convertir la demo técnica en una aventura con progresión, niveles, cooperación real y una dirección visual de alta calidad.

## Estado real de la rama 0.4.0

### Sistemas ya implementados en código
- Práctica individual y sesión cooperativa LAN por ENet/UDP 7777.
- Cliente online WebSocket seguro `wss://` con código privado y servidor dedicado para una sala de hasta dos jugadores.
- Perfil local persistente mediante `ConfigFile`.
- Guardado de progreso por nivel: puntos de control, recuerdos recogidos, tiempo acumulado, intentos, completaciones y mejor marca.
- Continuar partida desde el menú y reanudar desde el último punto de control.
- Dos zonas físicas de checkpoint; si el personaje cae, reaparece en el último checkpoint guardado.
- Cronómetro de partida, mejor tiempo y rango final (bronce, plata u oro).
- Ajustes persistentes para sensibilidad del joystick y respuesta de cámara.
- Puerta de cooperación, dos pulsadores, barra móvil con colisión, tres recuerdos y zona física de meta.
- HUD táctil, pausa, telemetría de FPS/frame time/draw calls/memoria y pruebas automáticas de juego y red.

### Lo que NO está terminado
- El personaje sigue siendo un rig provisional construido con geometría procedural. No hay todavía modelo humanoide GLB, esqueleto final ni clips de animación profesionales.
- El escenario sigue siendo una maqueta de baja complejidad visual. No es fotorrealista: faltan modelos de entorno, texturas PBR, vegetación de producción, materiales de terreno, iluminación y recursos de audio finales.
- Solo hay un recorrido de prueba. Aún no existe selector de varios niveles, campaña, biblioteca de minijuegos ni creador de personajes.
- El servidor online está preparado en el código y se prueba en localhost por CI, pero no hay una dirección pública desplegada ni matchmaking.
- Los resultados de CI no sustituyen pruebas en dos móviles físicos ni una sesión de 15 minutos para medir temperatura, consumo y estabilidad.

No se presenta el prototipo como un juego terminado ni se afirma que tenga gráficos fotorrealistas.

## Abrir el proyecto

1. Instala Godot 4.7.2 Standard.
2. Descarga o clona esta rama y abre `project.godot`.
3. Ejecuta `scenes/main.tscn`.

## Estructura

- `scenes/main.tscn`: escena de entrada.
- `scenes/player/player_avatar.tscn`: avatar temporal.
- `scripts/game/game_manager.gd`: ciclo de partida, spawner, objetivos, cronómetro, checkpoints, cámara y resultados.
- `scripts/core/game_profile.gd`: perfil, configuración y progreso persistente.
- `scripts/core/network_session.gd`: LAN ENet, cliente WebSocket, autenticación y servidor dedicado.
- `scripts/player/player_avatar.gd`: movimiento, salto, checkpoints y animación provisional.
- `scripts/player/humanoid_locomotion.gd`: locomoción procedural temporal.
- `scripts/world/world_builder.gd`: escenario, obstáculos, pulsadores, puerta, checkpoints, recuerdos y meta.
- `scripts/ui`: menú, HUD, pausa y joystick virtual.
- `server/`: guía de VPS, proxy TLS Caddy y unidad systemd.
- `tests/`: pruebas de escena, progreso, controles y dos clientes online.
- `docs/ASSET_PIPELINE.md`: requisitos para integrar modelos, animaciones y recursos PBR de producción.
- `main.gd`: prototipo monolítico anterior, conservado como referencia; no es la escena de arranque.

## Cómo jugar

- **Nueva partida:** inicia el recorrido desde el principio.
- **Continuar aventura:** aparece cuando existe una partida no completada; recupera recuerdos, tiempo y checkpoint guardados.
- **Wi-Fi local:** un jugador crea la partida y comparte la IP local y el puerto 7777; el segundo se une desde la misma red.
- **Online:** los dos jugadores introducen la misma dirección `wss://` y el mismo código privado configurado en el servidor.

El nivel actual es una única prueba vertical. En modo práctica la puerta cooperativa se deja abierta para poder recorrer el circuito en solitario.

## Controles y ajustes

- Android: joystick izquierdo y botón de salto independiente.
- PC: WASD o cursores y espacio.
- La pausa permite modificar la sensibilidad del joystick y la respuesta de la cámara; los valores se guardan en el perfil local.
- El botón de salto admite buffer de pulsación y tolerancia breve al abandonar una plataforma.

## Compilación y pruebas

El workflow de GitHub Actions importa el proyecto con Godot 4.7.2, ejecuta las pruebas de escena y de sistemas, levanta un servidor WebSocket local, conecta dos clientes, verifica firma/alineación y exporta un APK Android arm64 de depuración.

El APK es de desarrollo, no una publicación para Google Play. La CI no sustituye pruebas físicas en Android.

## Calidad visual y rendimiento

El proyecto sigue usando el renderizador Mobile, materiales compartidos y MultiMesh para vegetación estática. Se ha reducido la frecuencia de comprobación de obstáculos de cámara para evitar un raycast forzado en cada fotograma.

La meta de rendimiento es 60 FPS en dispositivos compatibles, con P95 estable. No se declara conseguida en todos los móviles sin mediciones físicas prolongadas. La mejora visual de producción requiere incorporar modelos GLB, esqueletos, animaciones y materiales PBR reales; aumentar polígonos procedurales no convierte el juego en fotorrealista.

## Seguridad

No subas contraseñas, códigos de sala, keystores, tokens ni archivos `.env` al repositorio. El código privado de producción solo debe estar en el entorno del servidor.
