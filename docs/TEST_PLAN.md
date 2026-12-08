# Plan de pruebas de la base Android

## CI e importación
- [ ] Godot 4.7.2 importa todos los recursos sin errores.
- [ ] La escena principal arranca en modo headless.
- [ ] Se genera un APK Android arm64 de depuración.
- [ ] El APK se instala y abre en un Android real.

## Práctica individual
- [ ] Menú visible en horizontal.
- [ ] Iniciar práctica y entrar en nivel.
- [ ] Joystick funciona en todas las direcciones.
- [ ] Saltar, colisionar y reaparecer tras caer.
- [ ] Recoger los tres recuerdos y llegar a meta.
- [ ] Pausar, continuar y volver al menú.

## Dos dispositivos en la misma Wi-Fi
- [ ] El anfitrión crea sesión y muestra IP.
- [ ] El segundo teléfono se une.
- [ ] Ambos ven dos avatares.
- [ ] Movimiento, salto y animación se reflejan.
- [ ] Los dos pulsadores abren la puerta solo con dos jugadores.
- [ ] Coleccionables y victoria coinciden en ambos dispositivos.
- [ ] Desconectar un teléfono no congela el otro.
- [ ] Cierre y nuevo intento de sesión no dejan nodos duplicados.

## Rendimiento
- [ ] FPS medio y percentiles de frame time.
- [ ] Memoria, temperatura y consumo en sesión de 15 minutos.
- [ ] Móvil objetivo, Android, GPU y renderer registrados.
- [ ] Prueba en un dispositivo medio y otro de gama baja.

La lista no se considera superada hasta que las pruebas se realizan en los dispositivos físicos. El workflow headless es solo una comprobación temprana.
