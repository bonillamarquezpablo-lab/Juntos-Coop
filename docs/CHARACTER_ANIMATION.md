# Locomoción y animación de personaje

## Objetivo de esta fase

Antes de integrar los personajes GLB definitivos, Juntos desarrolla una locomoción reutilizable sobre un rig humanoide temporal. El controlador se mantiene independiente de la malla y del modelo final.

## Rig provisional

El avatar de prueba contiene pelvis, torso y cabeza, además de cadenas articuladas de hombro/codo/mano y cadera/rodilla/tobillo/pie. El rig se crea una sola vez cuando aparece el jugador.

## Locomoción procedural

`scripts/player/humanoid_locomotion.gd` calcula las poses usando velocidad horizontal, estado de movimiento y orientación del personaje.

- Cadencia ligada al desplazamiento real del cuerpo, con ciclos más largos para caminar y zancadas más amplias al correr.
- Fase de balanceo/apoyo diferenciada: mayor tiempo de contacto al caminar y fase de vuelo más marcada en carrera.
- Elevación del pie y transición de talón a punta con curvas suaves, sin acelerar los pies cuando la cápsula no avanza.
- Zancada alterna, flexión de rodillas y elevación de cada pie durante su fase de balanceo.
- Transición de talón a punta en el apoyo aproximado del pie.
- Balanceo contrario de brazos y flexión de codos.
- Movimiento secundario de pelvis y caja torácica, contrapeso de torso al frenar/girar, respiración en reposo y pequeños movimientos de cabeza.
- Flexión y rotación secundaria de codos y hombros con retraso respecto a las piernas.
- Inclinación de aceleración/frenada y contrapeso al girar.
- Respiración y cambio de peso muy ligeros en reposo.
- Poses de salto y caída y compresión amortiguada al aterrizar.
- Mezcla suave entre reposo, marcha, carrera y giro.

La fase de apoyo usa un punto de contacto espacial capturado al entrar en apoyo y un IK de dos segmentos; sigue siendo un rig geométrico provisional, no un sistema de retargeting/captura de movimiento. La silueta y los gestos continúan limitados por las cápsulas y esferas del avatar temporal. Para un salto real de calidad visual hacen falta el personaje GLB, su esqueleto, skinning y clips profesionales.

## Sincronización en red

El propietario replica posición, orientación, velocidad horizontal y estado de animación. Los otros clientes suavizan la orientación/velocidad recibida y reconstruyen localmente las poses. No se transmiten las rotaciones de todos los huesos o articulaciones, reduciendo el tráfico de red.

## Presupuesto de rendimiento

- El controlador guarda referencias al rig; no crea nodos, temporizadores ni pistas durante el movimiento.
- Se actualiza un conjunto fijo de transformaciones.
- No se añaden cuerpos físicos para simular los huesos.
- El coste real se medirá en Android con uno y dos jugadores; no se presupone que el mayor número de articulaciones sea gratuito.

## Integración futura de personajes GLB

Al importar los personajes definitivos se deberá:

1. Verificar nombres, orientación, escala, jerarquía y pose de reposo del esqueleto.
2. Crear un adaptador entre las articulaciones del controlador y los huesos del `Skeleton3D`.
3. Retargetear Idle, Walk, Run, Jump, Fall y Land al esqueleto real.
4. Añadir IK de pies y ajuste a pendientes/superficies si las pruebas lo justifican.
5. Validar visualmente los movimientos y la sincronización entre dos Android.
6. Medir GPU, CPU, memoria, temperatura y estabilidad antes de aprobar los recursos finales.

Este prototipo no sustituye captura de movimiento ni animación final de producción. La calidad del resultado definitivo dependerá también de topología, skinning, pesos, proporciones y clips del modelo.
