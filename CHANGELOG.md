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
