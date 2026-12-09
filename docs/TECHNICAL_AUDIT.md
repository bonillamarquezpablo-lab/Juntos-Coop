# Auditoría técnica actual de Juntos

Última revisión estática: 9 de diciembre de 2026.
Rama revisada: `feat/android-foundation-v1`.
Esta auditoría describe el código de esta rama. Las pruebas CI no sustituyen las pruebas físicas con dos teléfonos.

## Sistemas que existen y tienen lógica implementada

- **Práctica individual:** crea el avatar, el HUD y permite recorrer el nivel.
- **Controles:** joystick táctil, salto, pausa y controles WASD/espacio para teclado.
- **Movimiento:** aceleración, frenada, salto, caída, reaparición y giro.
- **Mundo:** pista con colisiones, escalones, obstáculos, puerta, dos pulsadores y tres coleccionables.
- **Pulsadores y puerta:** la partida LAN/online comprueba que dos jugadores distintos estén sobre cada pulsador; el servidor/host autoriza la apertura.
- **Coleccionables:** se recogen por proximidad y el estado se sincroniza desde la autoridad de la partida.
- **Multijugador LAN:** ENet sobre el puerto 7777.
- **Transporte online:** cliente WebSocket seguro, código de sala y servidor dedicado de una sala y hasta dos jugadores.
- **Telemetría:** FPS, tiempos de fotograma, objetos de renderizado, draw calls y memoria estática.
- **Android:** workflow de CI importa, prueba, exporta y verifica un APK arm64.

## Sistemas que estaban presentes pero necesitaban completarse

- **Pulsadores:** antes solo cambiaban el estado lógico al detectar jugadores; no comunicaban claramente la activación en el escenario. Se añade indicador luminoso y elevación visual.
- **Meta:** antes la victoria se decidía por una coordenada longitudinal global, aunque había una línea dibujada. Se añade una zona física de llegada y se usa para contar a los jugadores.
- **Obstáculo móvil:** debe sincronizar su transform con el ciclo de física para que la colisión acompañe el movimiento visual.
- **Postura:** la cadera y el pie tenían una distancia objetivo demasiado corta para la longitud de los dos segmentos de pierna, obligando a flexionar las rodillas incluso al estar quieto. Se corrige la altura del rig y del objetivo de apoyo.

## Límites que siguen pendientes, sin presentarlos como terminados

- **Personajes realistas:** el avatar sigue siendo un rig procedural hecho con cápsulas y piezas geométricas. No hay todavía un personaje GLB/Skeleton3D con clips humanos de captura o animación profesional.
- **Online público:** el cliente y servidor están implementados y probados en localhost por CI; falta desplegar un servidor público con dominio y TLS.
- **Prueba LAN física:** las pruebas automáticas de dos clientes no equivalen a probar dos móviles reales en la misma Wi-Fi.
- **Contenido:** el nivel actual es una demostración corta, no una campaña. No hay todavía creador de personajes, guardado de progreso, minijuegos, audio, opciones completas ni selección de niveles.
- **Rendimiento:** 60 FPS en una captura no garantizan estabilidad prolongada. Falta medir P95, temperatura, memoria y consumo durante partidas largas en varios móviles.

## Siguiente orden de trabajo

1. Validar postura, apoyo, marcha, carrera, giro, salto y aterrizaje en Android.
2. Probar pulsadores, puerta, obstáculo, coleccionables y meta con dos dispositivos.
3. Reemplazar el rig temporal por un personaje GLB riggeado y clips reales.
4. Completar feedback audiovisual, recuperación de sesión y persistencia.
5. Perfilar CPU/GPU en móvil sin bajar la calidad visual.
