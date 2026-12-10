# Plan de pruebas de Juntos

La CI headless comprueba las rutas automatizables. Las casillas de pruebas con teléfonos físicos y redes externas permanecen pendientes hasta ejecutarlas en dispositivos reales.

## CI e importación
- [ ] Godot 4.7.2 importa todos los recursos sin errores.
- [ ] La escena principal arranca en modo headless.
- [ ] Las pruebas de modo práctica y telemetría pasan.
- [ ] El servidor WebSocket dedicado inicia en localhost.
- [ ] Dos clientes de prueba se autentican con el código correcto.
- [ ] Ambos clientes reciben los dos avatares replicados.
- [ ] Un código inválido o corto se rechaza antes de intentar conectar.
- [ ] El APK Android arm64 se exporta, firma y alinea correctamente.

## Joystick táctil
- [ ] El dedo se convierte correctamente de coordenadas del viewport a coordenadas locales del pad.
- [ ] El personaje se desplaza realmente en el mundo al mover el mando del HUD.
- [ ] El botón SALTAR envía una orden al jugador y produce velocidad vertical positiva.
- [ ] Movimiento y salto funcionan simultáneamente con dos dedos.
- [ ] La pausa y la pérdida de foco limpian entradas retenidas.
- [ ] Centro y zona muerta sin movimiento accidental.
- [ ] Direcciones cardinales y diagonales con recorrido limitado.
- [ ] Arrastrar y soltar el dedo sin pérdida del control ni movimiento residual.
- [ ] Un segundo dedo no roba el joystick y el botón de salto sigue siendo independiente.
- [ ] Cancelación del toque y pérdida de foco devuelven el joystick al centro.

## Práctica individual
- [ ] Menú visible en horizontal y adaptable.
- [ ] Iniciar práctica y entrar en nivel.
- [ ] Joystick en todas las direcciones.
- [ ] Saltar, colisionar y reaparecer tras caer.
- [ ] Recoger tres recuerdos y llegar a meta.
- [ ] Pausar, continuar y volver al menú.
- [ ] Reabrir una práctica limpia tras salir de una sesión anterior.

## Dos dispositivos en la misma Wi-Fi
- [ ] El anfitrión crea sesión y muestra IP.
- [ ] El segundo teléfono se une.
- [ ] Ambos ven dos avatares y controlan solo el suyo.
- [ ] Movimiento, salto y animación se reflejan.
- [ ] El personaje remoto gira hacia la dirección en la que se desplaza.
- [ ] El cambio de orientación y velocidad se interpola sin tirones visibles.
- [ ] Los dos pulsadores abren la puerta solo con dos jugadores.
- [ ] Coleccionables y victoria coinciden en ambos dispositivos.
- [ ] Desconectar un teléfono no congela el otro.
- [ ] Volver a crear una sesión no deja nodos duplicados.

## Dos redes diferentes (online)
- [ ] Desplegar servidor dedicado y proxy TLS en un VPS.
- [ ] Conectar un Android desde Wi-Fi doméstica.
- [ ] Conectar el segundo desde una red móvil o Wi-Fi externa.
- [ ] Código incorrecto rechazado.
- [ ] Tercer cliente rechazado cuando la sala está llena.
- [ ] Posición y animación remotas estables.
- [ ] Pulsadores, puerta, coleccionables y victoria sincronizados.
- [ ] Desconexión y cierre del servidor tratados sin bloquear el cliente.
- [ ] Repetir desde una red corporativa real para detectar restricciones de proxy.

## Locomoción procedural provisional
- [ ] Reposo, marcha y carrera con transición de velocidad.
- [ ] Ambos pies alternan la fase de elevación y apoyo aproximado.
- [ ] Balanceo contrario de brazos y compensación de torso/cabeza.
- [ ] Aceleración, frenada y giro no producen saltos de pose.
- [ ] Salto, caída y aterrizaje recuperan correctamente el estado de reposo.
- [ ] Los dos clientes ven orientación y estado de locomoción del compañero.
- [ ] El movimiento mantiene estabilidad durante una sesión prolongada.

## Rendimiento
- [ ] Medir FPS medio, P50, P95 y máximo de frame time.
- [ ] Registrar CPU, GPU, memoria, temperatura y consumo en 15 minutos.
- [ ] Repetir en móvil objetivo, un gama media y un gama baja.
- [ ] Medir en práctica y con dos jugadores online.
- [ ] Comprobar estabilidad sin reducir densidad o calidad visual.

La CI headless es una comprobación temprana. La lista no se considera superada hasta realizar las pruebas físicas con los dispositivos y redes indicados.


## Capas físicas — 0.8.9
- [ ] Los dos avatares usan `PLAYER` y no se bloquean entre sí.
- [ ] Los avatares siguen colisionando con `WORLD` (suelo, bloques, rampa y obstáculo).
- [ ] Daño, checkpoints, pickups y meta detectan ambos jugadores mediante la máscara `PLAYER`.
- [ ] Los raycasts de cámara e IK consultan `WORLD` y no se confunden con sensores.
