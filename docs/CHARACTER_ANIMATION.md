# Locomoción y animación de personaje

## Objetivo de esta fase

Antes de integrar los personajes GLB definitivos, Juntos utiliza un avatar articulado de prueba para desarrollar y medir una locomoción reutilizable. El controlador de movimiento no depende de una malla ni de un modelo concreto.

## Rig provisional

El avatar temporal contiene:

- Pelvis y torso con pivote independiente.
- Cabeza y cuello.
- Cadenas de pierna: cadera, rodilla y tobillo.
- Cadenas de brazo: hombro, codo y mano.
- Pies orientados hacia el eje frontal local del personaje.

## Controlador procedural

`scripts/player/humanoid_locomotion.gd` calcula una zancada ligera a partir de la velocidad horizontal y del estado replicado del personaje. Aplica:

- Fase de marcha alterna entre las piernas.
- Flexión de rodilla durante el avance de la pierna.
- Compensación de tobillo y movimiento contrario de brazos.
- Balanceo y elevación de pelvis, inclinación de torso y estabilización de cabeza.
- Respiración mínima en reposo.
- Poses de salto y caída y compresión amortiguada al aterrizar.

No crea cuerpos físicos adicionales, temporizadores, nodos por fotograma ni pistas de animación dinámicas. Las referencias del rig se enlazan una sola vez cuando se construye el avatar.

## Sincronización

El propietario calcula y replica `animation_state` y `locomotion_speed` junto con la transformación del avatar. Los demás clientes reproducen la locomoción localmente utilizando esos valores. Esto evita enviar rotaciones de cada articulación por la red.

## Integración futura de personajes GLB

El controlador se ha separado de la malla para facilitar una adaptación posterior a `Skeleton3D`. Al importar los personajes definitivos se deberá:

1. Verificar nombres, orientación, escala y jerarquía del esqueleto.
2. Crear un adaptador de huesos para pelvis, torso, cabeza, brazos y piernas.
3. Retargetear los estados Idle, Walk, Run, Jump, Fall y Land al esqueleto real.
4. Comparar las poses con el rig de prueba y validar que ambos jugadores ven las mismas animaciones.
5. Medir GPU, CPU, memoria y estabilidad en Android antes de aprobar los recursos finales.

El controlador actual es una base procedural de movimiento, no sustituye la captura de movimiento ni una animación final de producción. La calidad visual del personaje definitivo dependerá también de su topología, skinning, pesos y clips de animación.
