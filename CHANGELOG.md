- The motion preview uses package `com.juntoscoop.game.preview.motion`, version code 2, to avoid a signature conflict with the earlier online preview installation.
- GitHub Actions preserves the Android debug keystore between builds, so subsequent previews of this package can be installed as updates.
- Online two-client CI now checks that remote `locomotion_speed` and `animation_state` replicate while the partner is moving.

## Character locomotion prototype
- Replaces the placeholder AnimationPlayer swing with a reusable procedural humanoid locomotion controller.
- Adds articulated pelvis, torso, neck/head, shoulders, elbows, hips, knees, ankles and feet to the temporary avatar.
- Adds idle breathing, variable walk/run gait, opposite arm swing, jump/fall poses and landing compression.
- Replicates horizontal locomotion speed with animation state so remote clients can reproduce the gait locally instead of transmitting per-joint rotations.
- Adds headless regression checks for articulated chains and visible gait/landing pose changes.
- Final GLB characters are intentionally not integrated in this phase; a bone adapter and retargeting validation are documented for the next stage.

# Changelog

## 0.2.0-online-preview — preparación online y menú
- Añade transporte WebSocket para clientes Android con `wss://` y validación TLS del servidor.
- Añade servidor dedicado Godot con autenticación mediante código privado, máximo dos jugadores y expiración de conexiones no autenticadas.
- Conserva el anfitrión LAN ENet por UDP 7777.
- Añade modo servidor headless, ejemplo de proxy Caddy y unidad systemd.
- Rediseña el menú para separar práctica, LAN y conexión online.
- Añade pruebas CI de código privado incorrecto y dos clientes autenticados con replicación de avatares.
- Omite la telemetría de renderizado en el servidor headless y reinicia las muestras al empezar cada partida.
- El servidor online requiere despliegue en un VPS/dominio; esta versión no incluye matchmaking ni varias salas dinámicas.
- No se declara todavía validación física entre dos redes externas ni rendimiento sostenido en móviles distintos.

## Android foundation v0.1.0 — propuesta
- Reorganiza el arranque en GameManager, WorldBuilder, NetworkSession, PlayerAvatar, MainMenu y GameHUD.
- Añade práctica individual y sesión cooperativa experimental por LAN.
- Añade controles táctiles, pausa y métricas HUD de FPS/frame time.
- Añade un escenario corto con puerta de dos pulsadores, obstáculo móvil y tres coleccionables.
- Añade workflow de Godot 4.7.2 para importar, hacer smoke test y exportar APK Android de depuración.
- No añade personajes finales ni salas por Internet.
- Sin pruebas físicas de Android todavía. Los 60 FPS son objetivo, no resultado medido.
