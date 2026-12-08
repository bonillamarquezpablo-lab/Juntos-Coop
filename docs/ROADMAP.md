# Hoja de ruta de Juntos

## Fase A — Base Android reproducible
- Separar menú, sesión, controlador del jugador, mundo y HUD.
- Añadir modo práctica y recorrido cooperativo corto.
- Añadir controles táctiles y métricas ligeras.
- Añadir importación, smoke test y exportación de APK de depuración en GitHub Actions.

**Salida:** APK de depuración descargable desde Actions cuando CI pase.

## Fase B — Multijugador LAN estable
- Probar anfitrión y cliente en dos Android.
- Comprobar creación/destrucción del jugador, posiciones, animaciones, puerta, objetos y victoria.
- Medir latencia e interpolación.
- Resolver pérdida de conexión y reentrada sin estados contradictorios.

**Salida:** demo corta terminable por dos personas en dos móviles.

## Fase C — Rendimiento y mundo
- Perfilar en gama media y baja: CPU, GPU, tiempo de frame, memoria y temperatura.
- Corregir cuellos de botella medidos antes de cambiar calidad visual.
- Añadir checkpoints, tutorial, sonido y variedad de obstáculos.
- Preparar escenarios modulares y carga por zonas cuando el mundo crezca.

**Salida:** recorrido estable con objetivo 60 FPS en dispositivos compatibles, con medidas reales.

## Fase D — Personajes y animaciones de producción
- Integrar personajes GLB definitivos con esqueleto y clips coherentes.
- Añadir selección y guardado de avatar.
- Validar skinning, materiales, escala y LOD en Android.

## Fase E — Más contenido y juego remoto
- Minijuegos, campaña, progreso y menús de opciones.
- Servicio de salas por código y transporte compatible con NAT.
- Prueba entre redes distintas y posterior expansión a PC.
