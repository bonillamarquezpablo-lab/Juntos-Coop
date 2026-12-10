# Arquitectura de Juntos

## Escena y autoridad

`scenes/main.tscn` es la única escena de entrada y contiene el GameManager, el WorldBuilder y el MultiplayerSpawner. El antiguo prototipo monolítico se ha retirado del árbol activo para evitar dos puntos de entrada y lógica duplicada.

- `GameManager`: ciclo de partida, spawner, objetivos, checkpoints, tiempo, HUD, cámara y resultados. El servidor dedicado mantiene el cronómetro autoritativo y lo envía en el snapshot de incorporación.
- `GameProfile`: autoload para ajustes y progreso local persistente.
- `InventoryService`: inventario de sesión con catálogo de objetos, cantidades, stacks y restauración desde objetos persistidos.
- `ObjectiveTracker`: estados de objetivos, progreso y restauración de la sesión cooperativa o individual.
- `NetworkSession`: transportes LAN y online, timeouts, autenticación de sala y ciclo de conexión.
- `PlayerAvatar`: movimiento, autoridad del jugador propietario, salto y checkpoint individual. Usa la capa `PLAYER` y colisiona únicamente con `WORLD`, de modo que los avatares cooperativos no se bloquean entre sí.
- `PhysicsLayers`: contrato único de capas físicas (`WORLD` y `PLAYER`) compartido por cuerpos, sensores y raycasts.
- `HumanoidLocomotion`: locomoción procedural temporal, enlazada al rig de prueba.
- `WorldBuilder`: mundo continuo de 1.200 × 1.200 metros, campamento central y cuatro biomas; vegetación, rocas, espuma costera y formaciones de cueva se agrupan con MultiMesh. Conserva pulsadores, puerta, barra móvil, checkpoints, recuerdos y trigger de meta en la misma escena.
- `MainMenu` / `GameHUD`: flujo de partida, continuar, controles, pausa, ajustes, telemetría y panel de resultados con tiempo/rango.

## Perfil y progresión local

`GameProfile` persiste en `user://juntos_profile.cfg` usando `ConfigFile`. El perfil guarda:
- Sensibilidad del joystick y respuesta de la cámara.
- Estado de cada nivel: partida activa/completada, intentos, veces completado.
- ID y posición del último checkpoint.
- Coleccionables ya obtenidos.
- Tiempo de la partida, tiempo récord y máximo de coleccionables.

El menú ofrece continuar solo si existe una partida iniciada y no completada. Los eventos relevantes (checkpoint, recuerdo, pausa/salida y final) actualizan el perfil. El tiempo también se guarda periódicamente para tolerar cierres inesperados.

## Ciclo de juego

El recorrido de prueba implementa una vuelta completa:
1. Nueva partida o continuación.
2. Movimiento, salto, obstáculos y dos puntos físicos de control.
3. Recolección de tres recuerdos.
4. Cooperación mediante dos pulsadores y una puerta en sesiones de dos jugadores.
5. Entrada en la zona física de meta.
6. Registro de tiempo, mejor marca, cantidad de recuerdos y rango de finalización.

En práctica individual la puerta cooperativa se deja abierta para permitir completar el recorrido sin compañero.

## LAN local

El jugador anfitrión crea un servidor ENet UDP en el puerto 7777. El segundo dispositivo se conecta mediante la IP privada del anfitrión. La sesión LAN admite un anfitrión y un cliente.

## Online

Se utiliza `WebSocketMultiplayerPeer`. Los clientes usan `wss://`; el servidor Godot dedicado puede quedar detrás de Caddy u otro proxy inverso que termine TLS.

El servidor dedicado se inicia con:

```bash
godot --headless --path /opt/juntos -- --juntos-server
```

Variables de entorno:
- `JUNTOS_ROOM_CODE`: código compartido de 6 a 32 caracteres; obligatorio.
- `JUNTOS_PORT`: puerto WebSocket interno; por defecto 7778.
- `JUNTOS_BIND_ADDRESS`: dirección de escucha; por defecto `0.0.0.0`.

El servidor valida el código antes de crear el avatar del cliente. El proceso admite como máximo dos clientes autenticados; no representa un tercer jugador. La instancia es una sala privada única. La asignación dinámica de salas y el matchmaking requieren un servicio de lobby posterior.

El servidor/host tiene autoridad sobre la puerta, recuerdos, checkpoints y victoria. La posición y el estado de cada avatar se replican mediante MultiplayerSynchronizer desde la autoridad del propio jugador.

## Mundo continuo

El mapa utiliza un único suelo estático compartido de 1.200 × 1.200 metros. Los caminos y superficies de bioma son capas visuales sobre ese suelo, evitando fragmentar la navegación en múltiples escenas o añadir una colisión por cada tramo. El bosque agrupa troncos, copas compuestas, sotobosque y madera caída mediante MultiMesh; las estribaciones de montaña, la espuma de costa y las formaciones de la cueva también se instancian. Las regiones se distribuyen alrededor del campamento y se conectan por cuatro rutas.

La ampliación espacial incorpora hitos reconocibles, desniveles de ascenso y detalles específicos por bioma, pero el arte sigue siendo procedural/low-poly. Siguen pendientes los modelos GLB finales, fauna, misiones por región, edificios de producción, desniveles naturales extensos y pruebas de exploración prolongada. Los elementos decorativos que no requieren interacción no generan cuerpos físicos individuales.

## Rendimiento

- Renderizador Mobile.
- Los jugadores propietarios simulan física; los remotos usan el transform sincronizado a 30 Hz y reconstruyen su pose localmente mediante el controlador de locomoción.
- Salto con altura variable y ventana de gravedad reducida limitada; apoyo y velocidad constantes en superficies inclinadas.
- Raycast de cámara con exclusión del jugador cacheada y consultas de oclusión periódicas; el objetivo libre se actualiza de forma continua.
- Métricas de frame time media/P50/P95/P99/máximo para distinguir latencia sostenida de picos.
- Tope de ejecución cliente de 60 FPS.
- Materiales StandardMaterial3D compartidos y vegetación estática agrupada mediante MultiMesh.
- HUD de métricas actualizado cada 500 ms, no cada fotograma.
- Telemetría de media, P50, P95 y máximo de frame time, objetos, draw calls, primitivas y memoria.
- La consulta de obstáculos de la cámara se limita a intervalos de 75 ms; el suavizado visual se mantiene por fotograma.
- No se reduce la calidad gráfica automáticamente. Las optimizaciones se aplican tras identificar un coste real.
- 60 FPS es un objetivo; la validación final requiere pruebas de 15 minutos en dispositivos físicos y durante una sesión online.

## Límites actuales

- El personaje sigue siendo un rig temporal geométrico. No hay Skeleton3D final ni clips de animación de producción.
- El nivel es una única maqueta jugable; no existe todavía una campaña ni un selector de niveles.
- No hay servidor público desplegado, matchmaking ni prueba entre redes externas.
- La CI headless no valida temperatura, consumo, latencia real ni calidad visual en el teléfono.

Las pruebas automatizadas demuestran comportamiento de código en el entorno CI, no que todos los sistemas estén terminados para publicación.


## Marco de producción

La arquitectura objetivo, los contratos de los sistemas pendientes y los criterios visuales/de rendimiento están documentados en docs/PRODUCTION_FOUNDATION.md.
