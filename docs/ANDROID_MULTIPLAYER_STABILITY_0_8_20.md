# Multijugador Android — 0.8.20

## Diagnóstico
El avatar remoto recibía propiedades de posición y orientación cada 1/30 s por MultiplayerSynchronizer, pero el rig visible utilizaba directamente la última posición recibida. Cuando los paquetes llegaban en ráfagas o con variación de latencia, el desplazamiento se veía como saltos.

El gestor de sesión también trataba la pérdida del servidor como salida de partida: on_server_disconnected llamaba a _restore_menu(), que destruía todos los avatares, borraba el estado vivo y cerraba la conexión.

## Replicación y renderizado
- Posición, orientación de avance, velocidad y peso de reacción usan replicación ALWAYS (transporte no fiable): son datos continuos que se reemplazan por la muestra más reciente.
- Estados discretos, salud y lado del impacto usan ON_CHANGE (transporte fiable).
- La frecuencia de snapshots se mantiene en 30 Hz. No se aumenta indiscriminadamente el tráfico; los clientes interpolan el avatar remoto con un búfer de 85 ms.
- La interpolación usa posición lineal y orientación angular. Solo extrapola hasta 40 ms cuando aún no ha llegado una muestra futura. Un salto mayor de 2,5 m se trata como teletransporte/reaparición.
- La cápsula raíz conserva la última posición recibida para la lógica de red; VisualRoot permanece en el árbol del jugador, pero usa una transformación independiente para no heredar los saltos de la cápsula. El modelo visual se limita por fotograma y evalúa las animaciones con la distancia realmente mostrada.
- En servidor dedicado no se calcula la interpolación visual, ya que el servidor no renderiza los personajes.

## Resiliencia
- Si un compañero abandona una sesión LAN, el anfitrión conserva la escena y la convierte a continuidad individual: la puerta cooperativa se desbloquea para que la única persona restante pueda terminar.
- Si un jugador abandona una sesión con servidor dedicado, el servidor mantiene la autoridad, activa la continuación individual y avisa al cliente que permanece conectado. Cuando vuelve a entrar un compañero, el servidor y los clientes reactivan los objetivos cooperativos sin borrar el progreso guardado.
- Si un cliente LAN pierde al anfitrión, intenta abrir un nuevo servidor local. Su avatar se vuelve a crear a través del MultiplayerSpawner conservando posición, velocidad, salud, orientación y reacción al impacto. El estado del mundo y el progreso permanecen en el mismo GameManager.
- El HUD presenta la nueva dirección IP para que el antiguo anfitrión pueda volver a unirse.
- Si se pierde un servidor online dedicado, el cliente pasa a continuidad local y mantiene su mundo/progreso; la sesión compartida no puede continuar sin un servidor accesible.
- Cuando un compañero vuelve a entrar, se reactiva el requisito cooperativo para el resto del recorrido. Si la puerta ya se abrió durante el modo de recuperación, permanece abierta.

## Límites
- El búfer agrega aproximadamente 85 ms de latencia visual intencionada a los avatares remotos para suavizar variaciones de llegada. No retrasa el control del personaje local.
- La continuidad local no sustituye un servidor dedicado persistente tras una caída total de Internet. La migración automática está implementada para sesiones LAN; el otro dispositivo debe volver a unirse usando la nueva IP.
- La CI valida la interpolación, las pruebas de recuperación individual/cooperativa, el intercambio de dos clientes y el cierre limpio de WebSocket. La fluidez y la migración real del anfitrión LAN aún deben comprobarse con dos teléfonos y redes Wi-Fi/móvil.

## Correcciones tras la primera ejecución de CI
- El balanceo lateral del personaje se suma de forma aditiva a la pose existente de la pelvis; conserva las variaciones verticales, la compensación de giro y la solución IK. VisualRoot mantiene el transform mundial top-level de interpolación, por lo que la animación no altera la posición mundial del avatar remoto ni crea picos falsos de velocidad visual.
- La prueba de dos clientes espera el cierre explícito de cada WebSocket. El peer se desacopla de MultiplayerAPI antes del handshake; el socket se sondea hasta STATE_CLOSED, con un límite de dos segundos. CI exige CLEAN y PASS en ambos clientes.
- La validación automática comprueba la lógica local de cierre y el intercambio en localhost; todavía hace falta probar dos móviles físicos para validar jitter, reconexión y migración LAN sobre redes reales.
