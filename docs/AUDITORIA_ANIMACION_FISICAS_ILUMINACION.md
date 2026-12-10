# Auditoría integral — animación, física, colisiones e iluminación

**Proyecto:** Juntos, Godot 4.7.2  
**Versión revisada:** 0.8.7, build 26  
**Correcciones propuestas:** 0.8.8, build 27  
**Alcance:** inspección del código fuente, arquitectura de los sistemas y pruebas automatizadas. No es una medición en un teléfono físico.

## Resumen ejecutivo

La revisión encontró tres problemas reales:

1. **CORRER no tenía una ruta de entrada multitáctil explícita.** El HUD interceptaba manualmente el joystick, el salto y la cámara, pero delegaba el sprint a la señal GUI `toggled` de un botón. La prueba anterior emitía esa señal directamente: verificaba la lógica posterior, pero no reproducía el toque Android ni el caso de mantener el joystick con un dedo y pulsar CORRER con otro.
2. **El circuito apilaba colisionadores de suelo.** Ya existía `WorldGround`, un suelo físico continuo de 1.200 × 1.200 m, pero `MainPath` añadía otro `StaticBody3D` con una cara superior coplanar. Las plazas de inicio y meta añadían superficies casi coincidentes. Esas colisiones no aportaban una nueva superficie de soporte.
3. **La pose de carrera no seguía la intención de sprint.** El controlador procedural calculaba la mezcla de carrera únicamente desde la velocidad suavizada. Un personaje podía estar en estado `Run` y recibir velocidad de sprint, pero conservar parte de la pose de marcha si el joystick estaba inclinado a medias.

Las correcciones de esta rama abordan esos puntos y añaden regresiones que ejercitan la ruta real de toque y los cambios de física. La parte artística todavía tiene una limitación importante: el personaje continúa usando un rig geométrico provisional, sin esqueleto GLB ni clips de animación profesionales.

## 1. Controles: recorrido completo de CORRER

### Arquitectura encontrada

- `GameHUD` crea el botón `SprintButton` y mantiene el estado `sprint_active`.
- `GameManager._physics_process` pasa `hud.sprint_active` al jugador a través de `set_sprint_input()`.
- `PlayerAvatar` convierte esa orden en una velocidad objetivo de carrera.
- La aceleración y la animación se resuelven en el ciclo físico del personaje.

### Fallo de integración

El HUD ya poseía un enrutador táctil propio para permitir joystick + salto + cámara con varios dedos. El botón CORRER se había dejado en manos de la señal GUI `toggled`. La prueba existente llamaba a `emit_signal("toggled", true)`, de modo que saltaba la parte del problema que el jugador experimentaba en pantalla: detección de la posición, multitáctil y consumo del evento.

### Corrección propuesta en 0.8.8

- CORRER se captura de forma explícita desde `GameHUD._input`, usando coordenadas locales de canvas igual que los otros controles.
- El toque se marca como gestionado para evitar que la señal GUI produzca una segunda alternancia.
- Un dedo puede permanecer en el joystick y otro pulsar CORRER.
- Soltar el dedo de CORRER no detiene la carrera; un segundo toque la desactiva.
- En escritorio se añade la misma ruta explícita para el clic izquierdo sobre el botón.

### Criterio de aceptación

La prueba nueva debe:
1. colocar el primer dedo en el joystick;
2. mantener ese dedo mientras pulsa CORRER con un segundo;
3. confirmar que `sprint_active` y `PlayerAvatar._sprint_input` se activan;
4. comprobar un aumento medible de velocidad y el estado `Run`;
5. liberar el segundo dedo y comprobar que el sprint sigue activo;
6. pulsar otra vez y verificar que vuelve a la velocidad normal.

## 2. Animación y locomoción

### Sistemas que sí existen

- Estados `Idle`, `Walk`, `Run`, `Jump`, `Fall` y `Land`.
- Rig jerárquico provisional con pelvis, torso, cabeza, hombros, codos, caderas, rodillas y tobillos.
- IK de dos segmentos para las piernas.
- Captura de apoyo del pie mediante raycast, con el objetivo almacenado en coordenadas globales durante la fase de apoyo.
- Fase de marcha basada en la distancia realmente recorrida por `move_and_slide`, no solo en el tiempo.
- Compensación de aceleración, frenada y giro mediante inclinación de pelvis y torso.
- Springs para anticipación de salto y absorción de aterrizaje.
- Evaluación local de la locomoción visual de los avatares remotos.

### Desajuste de carrera

El peso de la pose de carrera se calculaba exclusivamente a partir de `_smoothed_speed`. Esa variable no tenía en cuenta que el jugador ya había solicitado sprint. Por eso el estado de juego podía ser `Run` mientras el torso y los brazos seguían demasiado cerca de la pose de marcha.

### Corrección propuesta en 0.8.8

- La mezcla visual de carrera toma el máximo entre el peso derivado de velocidad y un peso mínimo condicionado por el estado `Run`.
- La cadencia de pasos queda desacoplada de esa intención visual: la fase continúa avanzando por la distancia medida y la longitud de ciclo depende de la velocidad suavizada.
- Así se puede mostrar un trote/carrera reconocible a media inclinación sin hacer que los pies giren a una frecuencia propia de un sprint máximo.

### Límite artístico

El personaje se construye con primitivas geométricas y pivotes, no con un modelo humano de producción. La animación procedural puede mejorar la anticipación, el apoyo, la inercia y el seguimiento del torso, pero no puede crear la anatomía, silueta, expresividad, ropa, manos detalladas o deformación de piel de un modelo final. Para ese salto de calidad se necesita un GLB con Skeleton3D, skinning correcto y clips separados de reposo, marcha, trote, sprint, arranque, parada, giro, salto, caída y aterrizaje. Ese recurso todavía no está integrado.

## 3. Física y colisiones

### Arquitectura encontrada

- Jugador: `CharacterBody3D` con cápsula de radio 0,32 m y altura 2,55 m.
- Gravedad manual, límite de caída, aceleración/frenada, salto variable, coyote time y buffer de salto.
- Física a 60 ticks por segundo.
- Ángulo máximo de pendiente de 42°, velocidad constante sobre pendientes y `floor_stop_on_slope`.
- Mundo abierto con un suelo global de 1.200 × 1.200 m.
- Colisiones específicas para puerta, bloques, rampa, obstáculo móvil y zonas de interacción.

### Problema de superficies superpuestas

`WorldGround` ya proporciona la superficie de soporte continua. El colisionador adicional de `MainPath` estaba superpuesto con su cara superior; las plazas inicial y final creaban otras superficies casi coincidentes. No eran necesarias para el movimiento del personaje.

### Corrección propuesta en 0.8.8

- Se mantiene `WorldGround` como suelo físico continuo.
- `MainPath`, `StartPlaza` y `FinishPlaza` conservan sus meshes/materiales pero pasan a ser overlays visuales sin cuerpo físico.
- Los overlays del recorrido se elevan ligeramente para evitar z-fighting con el terreno.
- Se fija `safe_margin = 0.01`, `max_slides = 6` y `floor_snap_length = 0.24` m para controlar el margen y el seguimiento del suelo. Se conserva el ángulo máximo de pendiente.

### Límites pendientes

La CI puede validar la estructura de las colisiones y ejecutar el personaje en simulación headless, pero no sustituye una prueba física del circuito en un móvil: escalones, pendientes, impactos, obstáculos móviles y bordes deben revisarse durante una partida real. Tampoco se ha realizado una prueba de colisión entre dos dispositivos en una red real.

## 4. Iluminación y materiales

### Sistema existente

- Una luz solar direccional con dos cascadas dinámicas de sombra.
- Una luz lunar de relleno sin sombras.
- Cielo procedural y ciclo de día/noche de 30 minutos.
- Luz ambiental basada en el cielo, niebla de profundidad y tonemapping Filmic.
- Copas y sotobosque instanciados sin proyección de sombras para mantener un coste móvil razonable.

### Problemas de calidad observados en el código

- La energía ambiente diurna era 0,62, levantando bastante las sombras y reduciendo el contraste de volumen.
- El sol operaba con una distancia máxima de sombras de 38 m y blur 1,0.
- No había ajuste global explícito de contraste/saturación.
- El renderer móvil no debía cargar sin necesidad SSAO, GI ni niebla volumétrica.

### Corrección propuesta en 0.8.8

- Energía base solar: 1,38.
- Ambiente: transición de 0,20 nocturno a 0,54 diurno.
- Sombras solares: dos cascadas, 38 m de alcance (se mantiene el presupuesto móvil establecido), blur 0,75 y bias 0,025.
- Ajuste de color de bajo coste: contraste 1,06 y saturación 1,08.
- Rugosidad ligeramente refinada en los materiales principales del terreno y caminos.
- Se conserva una sola fuente de sombras dinámicas y no se activan SSAO, iluminación global ni niebla volumétrica.

## 5. Matriz de regresiones

| Área | Comprobación |
|---|---|
| Sprint táctil | El toque real entra por el HUD y activa el estado |
| Multitáctil | Un dedo mantiene joystick mientras otro pulsa CORRER |
| Velocidad | La velocidad medida aumenta respecto a la marcha |
| Animación | El estado Run activa el blend visual de carrera |
| Toggle | Soltar el dedo conserva el sprint; el segundo toque lo desactiva |
| Suelo | MainPath y las plazas no recrean colisiones coplanares |
| Cápsula | Margen seguro y floor snap quedan en los valores previstos |
| Iluminación | Filmic, color grading y dos cascadas siguen activos |
| Ciclo solar | El sol domina al mediodía y la luna rellena la noche |

## 6. Qué no certifica esta auditoría

- No se ha medido el FPS, la temperatura ni el consumo en un Galaxy S26 Ultra físico.
- No se ha comprobado visualmente el nuevo balance de luz en la pantalla del teléfono.
- No se han integrado todavía el modelo GLB humano ni los clips profesionales.
- Las pruebas headless demuestran lógica y estructura, no calidad artística final ni sensación táctil subjetiva.
