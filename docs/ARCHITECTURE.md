# Arquitectura incremental de Juntos

## Principio

Separar responsabilidades sin reescribir de golpe el prototipo original. La escena principal sigue siendo el punto de entrada y mantiene la coordinación de la partida durante esta etapa.

## Módulos introducidos

- `scripts/world/world_builder.gd`: construcción del escenario de prueba, iluminación, entorno, cámara, puerta cooperativa, obstáculo móvil y coleccionables.
- `scripts/player/player_factory.gd`: creación del cuerpo temporal del jugador, colisión y clips provisionales `Idle` y `Walk`.
- `scripts/ui/main_menu.gd`: menú adaptable, creación/unión de partida, entrada de IP y ayudas táctiles.
- `main.gd`: orquestación de sesión, entrada táctil, física y reglas del prototipo.

## Estado de las animaciones

Los clips actuales son animaciones provisionales aplicadas a la cápsula de prueba. No representan todavía locomoción final ni un rig humanoide. Cuando se incorporen personajes propios, se sustituirá el visual manteniendo un contrato común de esqueleto, nombres de animación y escala.

## Siguientes separaciones

1. Extraer el transporte de red y la autoridad de sesión.
2. Extraer el controlador de movimiento y la cámara.
3. Convertir el nivel de prueba en escenas y recursos reutilizables.
4. Incorporar puntos de control, estado autoritativo y reconexión.
5. Añadir perfiles de calidad y telemetría móvil.

## Rendimiento

El renderizador móvil y el objetivo de 60 FPS se conservan. No se afirma que el objetivo esté medido: debe verificarse en Android físico con FPS, percentiles de tiempo de fotograma, memoria y temperatura.
