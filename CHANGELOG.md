# Changelog

## 0.2.2-motion-preview — locomoción refinada
- Ajusta la cadencia de marcha/carrera a la velocidad horizontal suavizada.
- Añade elevación alterna de los pies y transición de talón a punta durante el ciclo de paso.
- Mejora el balanceo contrario de brazos, el contrapeso de pelvis/torso y la estabilización de cabeza.
- Añade inclinación por aceleración/frenada y mezcla suave del giro.
- Replica `facing_yaw` y suaviza la orientación remota para que el personaje mire hacia donde camina.
- Suaviza velocidad de locomoción recibida para evitar saltos de cadencia en clientes remotos.
- Amplía las pruebas de rig, pie alterno, inclinación al girar y orientación remota.
- Mantiene los personajes definitivos GLB fuera de esta fase; la adaptación Skeleton3D e IK completo siguen pendientes.
- Paquete independiente: `com.juntoscoop.game.preview.motion`, versión de Android 3.

## 0.2.1-motion-preview — primera locomoción procedural
- Añade rig provisional articulado para pelvis, torso, cabeza, brazos, caderas, rodillas, tobillos y pies.
- Introduce controlador procedural desacoplado de la malla para reposo, marcha, carrera, salto, caída y aterrizaje.
- Replica velocidad horizontal y estado de animación para reproducir poses localmente en cada cliente.
- Añade pruebas headless de articulación, zancada y aterrizaje.
- Prepara keystore de depuración persistente en GitHub Actions.

## 0.2.0-online-preview — preparación online y menú
- Añade transporte WebSocket para clientes Android con `wss://` y validación TLS.
- Añade servidor dedicado Godot con autenticación mediante código privado y máximo dos jugadores.
- Conserva el anfitrión LAN ENet por UDP 7777.
- Añade modo servidor headless, ejemplo de proxy Caddy y unidad systemd.
- Rediseña el menú para separar práctica, LAN y conexión online.
- Añade pruebas CI de código privado incorrecto y dos clientes autenticados con replicación de avatares.
- El servidor online requiere despliegue en un VPS/dominio; esta versión no incluye matchmaking ni varias salas dinámicas.

## Android foundation v0.1.0
- Reorganiza el arranque en GameManager, WorldBuilder, NetworkSession, PlayerAvatar, MainMenu y GameHUD.
- Añade práctica individual y sesión cooperativa experimental por LAN.
- Añade controles táctiles, pausa y métricas HUD de FPS/frame time.
- Añade escenario corto con puerta de dos pulsadores, obstáculo móvil y tres coleccionables.
- Añade workflow Godot 4.7.2 para importar, hacer smoke test y exportar APK Android de depuración.

