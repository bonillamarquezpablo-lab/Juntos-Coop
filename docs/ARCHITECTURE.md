# Arquitectura de Juntos

## Escena y autoridad

`scenes/main.tscn` contiene el GameManager, el WorldBuilder y el MultiplayerSpawner. El prototipo monolítico original se conserva como referencia y no es la escena de arranque.

- `GameManager`: ciclo de partida, spawner, objetivos, HUD y modo servidor dedicado.
- `NetworkSession`: transportes LAN y online, timeouts, autenticación de sala y ciclo de conexión.
- `PlayerAvatar`: movimiento, autoridad del jugador propietario y sincronización de estado/velocidad horizontal.\n- `HumanoidLocomotion`: locomoción procedural desacoplada de la malla, enlazada al rig de prueba y preparada para adaptarse a un esqueleto GLB. Incluye cadencia variable, elevación y giro de pies, contrapeso de brazos/torso y poses aéreas/aterrizaje.
- `WorldBuilder`: mundo de prueba, obstáculos, pulsadores, puerta y coleccionables.
- `MainMenu` / `GameHUD`: interfaz, controles táctiles, pausa y telemetría.

## LAN local

El jugador anfitrión crea un servidor ENet UDP en el puerto 7777 y genera su avatar. El segundo dispositivo se conecta mediante la IP privada del anfitrión. La sesión LAN admite un anfitrión y un cliente.

## Online

Se utiliza `WebSocketMultiplayerPeer`, compatible con la MultiplayerAPI de alto nivel de Godot. Los clientes usan `wss://`; el servidor Godot dedicado puede quedar detrás de Caddy u otro proxy inverso que termine TLS.

El servidor dedicado se inicia con:

```bash
godot --headless --path /opt/juntos -- --juntos-server
```

Variables de entorno:
- `JUNTOS_ROOM_CODE`: código compartido de 6 a 32 caracteres; obligatorio.
- `JUNTOS_PORT`: puerto WebSocket interno; por defecto 7778.
- `JUNTOS_BIND_ADDRESS`: dirección de escucha; por defecto `0.0.0.0`.

El servidor valida el código antes de crear el avatar del cliente. El proceso admite como máximo dos clientes autenticados; no representa un tercer jugador. La instancia es una sala privada única. La asignación dinámica de salas y el matchmaking requieren un servicio de lobby posterior.

El servidor tiene autoridad sobre la puerta, coleccionables y condición de victoria. La posición y animación de cada avatar se replican mediante MultiplayerSynchronizer desde la autoridad del propio jugador.

El cliente exige TLS para URL online públicas y no desactiva la validación del certificado. El servidor no debe exponerse directamente con WebSocket sin TLS.

## Rendimiento

- Renderizador Mobile.
- Tope de ejecución cliente de 60 FPS.
- Materiales StandardMaterial3D compartidos.
- Vegetación estática instanciada con MultiMesh.
- HUD de métricas actualizado cada 500 ms, no cada fotograma.
- Telemetría de media, P50, P95 y máximo de frame time, objetos, draw calls, primitivas y memoria.
- No se reduce la calidad gráfica automáticamente. Las optimizaciones se aplican tras identificar un coste real.
- 60 FPS es un objetivo; la validación final requiere pruebas de 15 minutos en dispositivos físicos y durante una sesión online.

## Límites de validación

Las pruebas headless y la CI demuestran que el código arranca y que los clientes pueden intercambiar datos dentro del entorno de pruebas. No prueban por sí solas redes de trabajo, NAT, restricciones de proxy, latencia real, temperatura ni estabilidad en teléfonos.
\n## Animación de personajes\n\nEl avatar temporal usa un rig jerárquico articulado y `HumanoidLocomotion` para reposo, marcha, carrera, salto, caída y aterrizaje. La velocidad horizontal y el estado de animación se replican; cada cliente calcula las poses localmente, evitando transmitir las rotaciones individuales de cada articulación. La integración de los personajes definitivos requiere un adaptador de huesos y retargeting específico del esqueleto importado. Véase `docs/CHARACTER_ANIMATION.md`.\n\nLa orientación visual remota interpola el ángulo recibido; el controlador aplica una mezcla de giro para evitar que el torso y los hombros respondan con un salto cuando llega un paquete. La fase de apoyo del pie es una aproximación visual y aún no equivale a IK de contacto completo sobre pendientes.\n