# Changelog

## Base de progresión persistente — trabajo en curso
- Conecta los volúmenes de checkpoint del mundo al gestor de partida y replica el checkpoint desde la autoridad.
- Actualiza el punto de reaparición de todos los avatares al activar un checkpoint.
- Persiste checkpoint, coleccionables y tiempo de la partida individual.
- Añade Continuar partida y restauración de posición/coleccionables desde el guardado.
- Registra el tiempo y los coleccionables al completar el nivel.
- Añade pruebas headless para checkpoints, guardado, restauración y continuación.
- Documenta la brecha entre la demo actual y un juego de producción; define hitos de arte, sistemas, cooperativo y rendimiento.


## 0.3.2-world-systems-and-posture — postura, pulsadores y meta funcionales
- Eleva la pelvis y ajusta la cápsula de colisión y la posición del pie para alinear mejor la longitud de la pierna con el apoyo; reduce la flexión permanente de rodillas en reposo.
- Reduce la elevación del pie y acorta el paso provisional para transiciones menos exageradas.
- Los pulsadores ahora muestran claramente cuándo están pisados, con luz y movimiento propios; el estado se replica a ambos jugadores sin enviar mensajes redundantes cada fotograma.
- La meta dispone de un área física de llegada; la victoria deja de depender solo de cruzar una coordenada global.
- El obstáculo móvil sincroniza su transform con la física para mantener la colisión junto a la barra visible.
- Añade pruebas de regresión para postura, pulsadores, obstáculo y zona de meta.
- El personaje continúa siendo provisional; se mantiene pendiente la integración de un GLB humanoide con animaciones reales.


## 0.3.1-grounded-motion-camera-preview — zancada por distancia y cámara con colisión
- Sincroniza la fase de marcha con la distancia realmente recorrida; evita que los pies ciclen a una cadencia fija al variar la presión del joystick.
- Captura el punto de apoyo del pie con una consulta física únicamente al entrar en fase de apoyo, excluyendo el cuerpo del jugador; eleva el pivote del tobillo hasta la altura de la suela para evitar que el pie se hunda, sin añadir raycasts por fotograma.
- Ejecuta el IK y las consultas de apoyo en el tick de física, evitando consultar el espacio físico desde el render.
- Mezcla toda la trayectoria del pie con el peso de locomoción para que ambos pies vuelvan a una pose neutra al detenerse.
- Añade resolución de obstáculos para la cámara de tercera persona: acerca suavemente la cámara cuando una pared, puerta u objeto se interpone entre cámara y personaje.
- Añade una comprobación de regresión que verifica que el tobillo conserva su anclaje mientras el personaje avanza.
- Mantiene la cámara amortiguada y el objetivo adelantado por velocidad.


## 0.3.0-natural-movement-preview — física y movimiento más naturales
- Cambia la marcha y la carrera a una cadencia que responde a la velocidad real y acorta el apoyo del pie al correr.
- Mantiene cada pie apoyado en su posición mundial durante la fase de contacto y lo libera al comenzar el siguiente paso.
- Mejora la compensación de pelvis, pecho, cabeza y brazos durante aceleración, frenada, giro, salto y aterrizaje.
- Añade compresión amortiguada al aterrizar y una inclinación visual suave para superficies inclinadas.
- Sustituye el movimiento instantáneo por aceleración, frenada, control aéreo y velocidad analógica según cuánto se incline el joystick.
- Ajusta la cámara de tercera persona para encuadrar mejor el personaje en pantallas móviles.
- Añade textura de variación del terreno y copas agrupadas para dar más volumen al bosque manteniendo MultiMesh.
- Mantiene las sombras cercanas y reduce las cascadas y la distancia de sombra para aliviar el renderizado móvil.
- Extiende las pruebas para comprobar caminar, correr, frenar y encuadre de cámara.
- El modelo sigue siendo un rig procedural provisional; para animación humana de alta fidelidad habrá que integrar un personaje GLB riggeado y sus animaciones.


## Ajuste posterior a 0.2.4 — seguimiento táctil unificado
- Centraliza en el HUD la captura de ambos dedos: joystick y SALTAR ya no compiten por el mismo evento táctil.
- El dedo del joystick se sigue durante todo el arrastre aunque salga del área del mando; soltar el segundo dedo no corta el movimiento.
- Restablece el joystick y los índices táctiles al pausar, perder el foco o volver al menú.
- Añade tolerancia de salto al borde de plataformas (coyote time) y mantiene el buffer de pulsación.
- Amplía las pruebas para recorrer la ruta real de entrada del HUD, movimiento del jugador y salto.


## 0.2.4-controls-preview — controles táctiles corregidos
- Convierte las posiciones de toque del viewport a coordenadas locales del joystick; corrige la causa del mando que no respondía en pantalla.
- Captura el dedo propietario y sigue su arrastre fuera del área visual; un segundo dedo no roba ni libera el control.
- Rediseña el pad con mayor superficie, anillos de recorrido, zona muerta menor y curva de respuesta más progresiva.
- El botón SALTAR procesa eventos táctiles explícitos en Android, independiente de la emulación de ratón.
- Añade buffer de salto para no perder la pulsación durante el aterrizaje o el primer contacto con el suelo.
- Limpia las entradas al pausar, perder el foco o salir de la partida.
- Añade pruebas de integración que verifican movimiento real del jugador desde el HUD y salto simultáneo con el joystick.
- Paquete de actualización: \`com.juntoscoop.game.preview.motion\`, código 5.

## 0.2.3-motion-preview — apoyo del pie e IK procedural
- Sustituye el balanceo angular simple por una resolución procedural de dos segmentos para cadera, rodilla y tobillo.
- Separa las fases de balanceo y apoyo: el pie avanza en arco y vuelve a una altura de contacto estable mientras el cuerpo pasa sobre él.
- Compensa la oscilación vertical de la pelvis para limitar la penetración y el deslizamiento visible del pie en terreno plano.
- Mezcla el solucionador con la pose aérea existente y conserva la carga de rodilla al frenar, el movimiento de brazos, torso, cabeza, giros y aterrizaje.
- Amplía las pruebas para comprobar elevación del pie durante la zancada y retorno de ambos pies al plano de apoyo al detenerse.
- El ajuste es procedural y todavía no sustituye IK de terreno con raycast, retargeting de esqueletos GLB ni animaciones capturadas.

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

