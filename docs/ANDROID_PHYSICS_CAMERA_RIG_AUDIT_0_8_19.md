# Auditoría de rig, física y cámara Android — 0.8.19

## Jerarquía anatómica
El rig runtime conserva sus 53 huesos, pero ahora respeta cadenas continuas:
- Pelvis/Hips → SpineLower → Spine → SpineMid → SpineUpper → Neck → Head.
- SpineUpper → clavícula izquierda/derecha → brazo superior → antebrazo → muñeca → falanges.
- Hips → muslo → pierna inferior → pie → dedos y puntas.

Los pivotes del torso y de la cabeza se recolocan en el espacio local de su nuevo padre para conservar su posición global de reposo. El informe del rig valida los principales enlaces jerárquicos antes de declarar la anatomía consistente.

## Animación
- Columna, cuello y cabeza mantienen capas aditivas independientes.
- Clavículas soportan la cadena de brazos, preservando la oscilación de hombros, codos, muñecas y dedos.
- La IK de dos huesos se conserva; las rotaciones de cadera, rodilla y tobillo se aproximan mediante respuesta exponencial en tiempo físico para evitar saltos de pose.
- El anclaje de planta, las normales de superficie y el toe-off siguen activos.

## Física de locomoción
- CharacterBody3D usa safe_margin 0,015 m, max_slides 8, floor_snap_length 0,30 m y floor_max_angle 45°.
- Se conserva el cuerpo cápsula, las capas WORLD/PLAYER, la aceleración, las velocidades, el salto variable, la ventana de salto almacenado y coyote time.
- El cuerpo permanece vertical; la inclinación por pendientes se aplica al rig visual y a los apoyos, no a la cápsula física.

## Cámara conectada a colisiones y física
- El objetivo sigue el desplazamiento horizontal y añade una anticipación vertical acotada según la velocidad de salto/caída.
- La normal del suelo aporta una corrección pequeña al punto de enfoque en pendientes.
- La colisión de cámara usa ShapeCast3D esférico de radio 0,22 m, margen 0,03 m y consulta a 30 Hz sobre la capa WORLD.
- El barrido excluye el cuerpo del jugador; la contracción ante obstáculos es rápida y la recuperación a distancia abierta es progresiva.

## Validación y límites
- Smoke tests comprueban padres anatómicos, poses, valores físicos y volumen de despeje de cámara.
- CI no prueba deformación de una malla humana ni sustituye pruebas visuales y físicas en Android.
- Para un resultado anatómico final de producción será necesario integrar el modelo humano GLB con topología, pesos de skinning y retargeting de animaciones. Este cambio prepara y valida la estructura del esqueleto, pero no inventa ese modelo.
- La fluidez, la respuesta táctil, los contactos reales y la cámara alrededor de obstáculos deben comprobarse en el teléfono Android.
