## 0.8.15 — Construcción escalonada del mundo

- WorldBuilder retrasa el inicio de la generación hasta que la escena raíz haya podido crear la interfaz de carga.
- La construcción del mundo cede fotogramas entre regiones y dentro de los lotes mayores de árboles, arbustos, picos, rocas, costa y hierba.
- La UI recibe porcentajes de etapa y no muestra el menú hasta la señal world_build_completed.
- Los tests de integración y el cliente online esperan el estado de mundo listo.
- Esto reduce picos de trabajo de arranque; no significa que la generación ocurra en GPU/worker threads ni garantiza más FPS. Medir dispositivos reales antes de aceptar el resultado de rendimiento.

# Auditoría técnica

## 0.8.14 — Caché persistente del mundo

- Las texturas procedurales `ground` y `path` pasan por `WorldAssetCache`.
- CI genera PNG versionados dentro de `res://assets/generated`, que se empaquetan en la instalación.
- En el primer uso se copian bajo `user://cache/world` dentro del almacenamiento privado de la app.
- La carga valida dimensiones (256 × 256) y formato RGBA8; las entradas inválidas se regeneran.
- Los mipmaps se reconstruyen al crear la textura de GPU y las referencias se conservan en caché durante la sesión.
- El smoke test comprueba escritura en disco, recuperación tras vaciar la caché de memoria y registro de un hit de disco.
- Alcance deliberado: esta revisión acelera la preparación de las dos texturas procedurales repetidas; no afirma que todo el mundo esté precargado en RAM ni que los FPS aumenten. El mundo sigue construyéndose antes de habilitar el menú.

# Auditoría técnica actual de Juntos

Base auditada: Juntos 0.8.12 integrada en `main`; despeje volumétrico de cámara 0.8.13 en validación.
Fecha de actualización: 10 de diciembre de 2026.
Esta es una revisión del código de la rama, no una certificación de publicación.

## Sistemas implementados en código

- **Perfil local:** ConfigFile en `user://juntos_profile.cfg`, ajustes y estado por nivel.
- **Inventario inicial:** servicio extensible con catálogo, stacks, consumo y reconstrucción del fragmento de memoria a partir de coleccionables persistidos. Los consumibles y llaves están definidos, pero todavía no se obtienen ni usan en el nivel.
- **Objetivos:** tracker de estados y progreso para abrir la puerta cooperativa, recuperar recuerdos y alcanzar la meta; la sesión restaura el progreso desde snapshots y perfil.
- **Nueva partida/continuar:** el menú distingue partida pendiente de nivel completado.
- **Guardado de progreso:** checkpoints, recuerdos, tiempo acumulado, intentos, completaciones y mejor tiempo. El servidor dedicado conserva la autoridad del tiempo de sesión y no escribe perfiles de jugador en su propio almacenamiento.
- **Checkpoint/reaparición:** dos zonas físicas; los jugadores guardan el punto de reaparición y lo recuperan al caer.
- **Resultado de nivel:** cronómetro autoritativo de sesión, mejor marca local, cantidad de recuerdos y rango mostrado en el HUD.
- **Ajustes:** sensibilidad del joystick y respuesta de la cámara, persistentes.
- **Control de jugador:** joystick, salto de altura variable, aceleración/frenada, gravedad, coyote time, buffer de salto, apoyo en pendientes y locomoción procedural; los avatares remotos también evalúan su animación a partir del movimiento replicado.
- **Mundo:** escena continua de 1.200 × 1.200 m con campamento central y cuatro regiones; suelo único con colisión, rutas visuales, 480 árboles, 720 arbustos, roble antiguo, 38 cumbres con colisión agrupada, 160 rocas de estribación, 64 rocas de costa, rampa/mirador con base física, océano, espuma, faro con colisión, cueva y galería. Las tres tiendas del campamento también disponen de colisión simplificada. El recorrido cooperativo conserva obstáculo móvil, dos pulsadores, puerta, tres recuerdos, checkpoints y meta.
- **Cooperación:** anfitrión LAN, cliente LAN y transporte cliente/servidor WebSocket con código privado y sala de dos jugadores.
- **Telemetría:** FPS, media/P50/P95/máximo de frame time, objetos, draw calls, primitivas y memoria.
- **Android:** workflow de CI importa, prueba, exporta y valida APK arm64.

## Colisiones naturales — 0.8.10 y 0.8.11

- En 0.8.10, los 480 troncos del bosque y el tronco del roble antiguo se aproximan mediante una única malla cóncava estática de bajo detalle.
- En 0.8.11, los 28 árboles de borde y 18 rocas de camino, las 160 rocas de montaña y 64 piedras de costa se agrupan en un único collider estático por conjunto.
- Cada cuerpo usa layer WORLD y mask PLAYER. Las copas, hierba, arbustos y troncos caídos siguen sin colisión para no bloquear el paso ni añadir miles de contactos.
- Se mantienen los MultiMeshes, el número de instancias y la geometría visual. La CI verifica recursos y máscaras; el ajuste de contactos y navegación todavía requiere prueba en móviles físicos.

## Cumbres, estructuras y cadencia ambiental — 0.8.12

- Las 38 cumbres se convierten en una única malla cóncava estática de 1.596 vértices. Antes de crear las colisiones, se desplazan las cumbres que invadirían el corredor de la rampa; la prueba revisa las 38 instancias respecto a ese pasillo.
- Las tiendas del campamento usan un casco cónico de cinco lados con una única colisión simple por tienda. La base del mirador y el fuste del faro usan cilindros físicos.
- El ciclo de 30 minutos mantiene su duración y fase; el refresco del cielo/ambiente se fija en 0,5 s (2 Hz) mediante una constante comprobable. No se cambia la frecuencia de simulación física ni la animación del mundo.
- No se alteran las mallas visibles, vegetación, luces, materiales ni sombras; solo se añaden formas físicas y se corrige la cadencia de actualización ambiental.

## Cámara con despeje volumétrico — 0.8.13

- La antigua consulta por rayo no tenía anchura y podía permitir que la cámara atravesara esquinas y troncos por clipping lateral. Se sustituye por ShapeCast3D con SphereShape3D de radio 0,18 m, colisión WORLD, un resultado máximo y margen 0,04 m.
- La consulta sigue muestreándose a intervalos de 75 ms, excluye el cuerpo del jugador y se actualiza de forma inmediata en cada muestra. Esto acota el coste frente a ejecutarla en todos los fotogramas.
- La cámara se contrae con una respuesta acelerada cuando aparece una obstrucción y conserva una recuperación interpolada cuando se despeja. Se mantiene la misma lente, sensibilidad, offset, eje invertido y movimiento relativo a cámara.
- La CI valida tipo, radio, máscara, margen y presupuesto de resultados; el comportamiento visual en esquinas estrechas debe comprobarse en un dispositivo real.

## Mejoras de rendimiento y comportamiento — 0.8.0

- Las transformaciones de jugadores se sincronizan a 30 Hz y el cliente remoto calcula localmente la animación procedural según la distancia y estado replicados; evita que el avatar remoto quede estático.
- La cámara reutiliza su exclusión de jugador en el raycast y actualiza la obstrucción a intervalos, interpolando hacia un objetivo actualizado cada fotograma.
- Movimiento con aceleración/frenada más progresiva, control aéreo moderado, salto de altura variable y apoyo constante en pendientes.
- Iluminación móvil con ciclo día/noche: el sol cambia de azimut y elevación, conserva sombras dinámicas en dos cascadas y transiciona cielo, ambiente y niebla; la luna aporta relleno sin sombras adicionales.
- Tonemapping filmic y niebla de profundidad; se evita GI/SSAO/niebla volumétrica por coste y compatibilidad.
- El monitor presenta media, P95, P99 y máximo de frame time; no expone tiempo GPU por no disponer de una medida fiable en esta ruta CI.

## Mejoras de rendimiento en esta fase

- El seguimiento de cámara mantiene el suavizado por fotograma, pero reduce la consulta forzada de obstáculos a intervalos de 75 ms.
- La telemetría del HUD se actualiza cada 500 ms, no cada fotograma.
- Vegetación estática mediante MultiMesh y materiales compartidos.
- No se reduce la calidad gráfica de forma automática.

## Ajustes de experiencia móvil — 0.8.4

- Sprint del HUD: acción de toque alterno, con prioridad de hit-test frente al joystick para evitar solapamientos en pantallas estrechas.
- Locomoción: ciclo de marcha/carrera ligado a la distancia real, más tiempo de apoyo en marcha, elevación y longitud de zancada ampliadas y movimiento secundario de torso, cabeza, hombros y codos.
- Iluminación: actualización de cielo/ambiente del ciclo de día reducida a 2 Hz; en un ciclo de 30 minutos, el paso de 0,5 s no produce saltos perceptibles. Se mantiene una sola luz direccional con dos cascadas dinámicas; se recalibran contraste ambiental, energía solar y suavidad de sombra.
- La CI cubre el comportamiento de sprint por toque y la cadencia de zancada. No mide GPU ni FPS reales de un dispositivo físico.

## Ajustes móviles — 0.8.5

- CORRER ahora es un Button nativo en modo toggle. La interfaz GUI recibe el toque Android/iOS y emite `toggled`; ya no depende de convertir coordenadas de pantalla en un hit-test manual.
- La animación aplica seguimiento amortiguado a pelvis, torso, cabeza, hombros y codos. El IK de piernas y la fase por distancia real se mantienen.
- Las sombras solares siguen activas en dos cascadas, con alcance de 38 m. Copas de árboles y sotobosque instanciados no proyectan sombras; troncos y elementos principales mantienen la iluminación dinámica.
- En la base 0.8.5 el ciclo de cielo/ambiente se actualizaba a 1 Hz pese a la cadencia de 2 Hz prevista; 0.8.12 corrige esa discrepancia a 2 Hz. El ciclo de 30 minutos permanece sin cambios.
- La CI prueba el estado toggle y la velocidad de carrera; verifica el presupuesto de sombras. No sustituye una medición de GPU/FPS en el Galaxy S26 Ultra ni en dispositivos de gama baja.

## Ajustes — 0.8.7

- La cámara invierte ambos ejes: el gesto táctil y el stick derecho usan la misma convención de signos.
- La resolución 3D se regula en ventanas de un segundo. Si la media supera 17,8 ms y al menos el 20 % de los fotogramas rebasa 18 ms, reduce el factor en pasos de 0,02 hasta 0,92. Con media inferior a 16,8 ms y pocos fotogramas lentos, recupera resolución en pasos de 0,02 hasta 1,0. La interfaz 2D no se escala.
- El regulador usa el escalado bilineal del búfer 3D, disponible en los renderizadores; actúa como ayuda cuando el renderizado limita los FPS, no como solución a un cuello de botella de CPU.
- El terreno, el claro del campamento y los caminos usan mipmaps y filtrado anisotrópico 4x. No aumenta geometría, densidad ni draw calls.
- La configuración conserva 60 FPS máximos y el renderizador Mobile. La CI valida la lógica y los signos; no puede certificar FPS o temperatura de un teléfono físico.

## Correcciones de auditoría — 0.8.8

- **CORRER:** la compilación anterior dependía del `toggled` de un `Button` nativo, mientras que joystick y salto ya se capturaban manualmente con coordenadas de canvas. La prueba previa emitía `toggled` directamente, por lo que no cubría la ruta real de toque ni el uso multitáctil. La nueva ruta captura `InputEventScreenTouch` en el HUD, transforma la coordenada mediante `make_canvas_position_local`, alterna el sprint y marca el evento como consumido para evitar doble activación del GUI. La liberación del dedo no cambia el estado; un segundo toque lo desactiva.
- **Animación:** el modo Run se reconocía con un umbral de velocidad que podía dejar un sprint parcial en Walk. Además, `run_weight` dependía solo de la velocidad suavizada y no del estado Run. El estado de carrera ahora activa un blend mínimo del torso/brazos y el ciclo de paso se calcula por separado a partir de la velocidad y la distancia recorrida.
- **Física:** `WorldGround` ya era una superficie de colisión continua de 1.200 × 1.200 m, pero `MainPath` añadía otro `StaticBody3D` con una cara superior coplanar; StartPlaza y FinishPlaza añadían superficies casi coincidentes. Se mantienen los tres meshes como overlays visuales, pero solo `WorldGround` resuelve el suelo en esas zonas. El personaje conserva cápsula de 2,55 m, radio 0,32 m, ángulo de suelo de 42° y 60 Hz; se calibra `safe_margin` y `floor_snap_length` para mejorar el contacto en escalones.
- **Iluminación:** el sistema ya utilizaba un único sol con dos cascadas, luna sin sombras, cielo procedural, luz ambiental del cielo, niebla de profundidad y tonemapping filmic. La revisión reduce el relleno ambiente diurno para recuperar volumen, aumenta ligeramente la energía solar, mejora el filtro de color y suaviza las sombras manteniendo el alcance de 38 m y las dos cascadas del presupuesto móvil. No se activan SSAO, GI ni niebla volumétrica.
- **Validación automatizada:** la nueva regresión pulsa el botón a través de `GameHUD._input` con un dedo manteniendo el joystick con otro, verifica que `PlayerAvatar._sprint_input` llega a true, compara la velocidad antes/después, comprueba Run blend y verifica la desactivación al segundo toque. También impide que reaparezcan colisionadores de suelo duplicados y comprueba la corrección de color.

## Colisión natural del bosque — 0.8.10 (build 29)

- Los troncos de 480 árboles y el tronco del roble antiguo se convierten en una única `ConcavePolygonShape3D` estática, dentro de un `StaticBody3D` con capa WORLD y máscara PLAYER.
- Las copas, el sotobosque y los arbustos conservan su representación visual instanciada y no añaden colisión innecesaria.
- La malla de colisión usa 8 segmentos por tronco y una geometría más simple que la malla visible; no altera el aspecto, número de árboles ni densidad del bosque.
- La regresión comprueba el número mínimo de vértices de colisión, el contrato de capas y que exista un único nodo de colisión agregado.
- La CI comprueba construcción y parseo. La respuesta del jugador al rodear troncos debe verificarse en un móvil físico.

## Limitaciones importantes

- **Visuales:** el personaje continúa siendo un rig geométrico provisional. El mundo es procedural/low-poly: el bosque usa 480 troncos con copas compuestas, 720 arbustos y 32 troncos caídos; las estribaciones agrupan 160 rocas, la costa 104 parches de espuma y la cueva 34 formaciones superiores y 34 inferiores. No es fotorrealista.
- **Animación:** la locomoción es procedural; no hay Skeleton3D/GLB final ni clips profesionales.
- **Audio:** todavía no hay banda sonora ni banco de efectos de producción.
- **Contenido:** solo existe un recorrido de prueba; no hay campaña ni selector de niveles múltiples.
- **Online:** el protocolo pasa pruebas locales de CI, pero falta VPS/dominio/TLS público, lobby y prueba entre redes reales.
- **Móviles:** CI no mide GPU, temperatura, consumo, latencia real ni estabilidad de 15 minutos en Android físico. La iluminación calibrada con filmic y sombras en dos cascadas debe revisarse visualmente en pantalla real.

## Criterio de aceptación

La CI debe pasar importación, smoke tests, progresión, checkpoints, guardado, ajustes, red de dos clientes, exportación y firma del APK. Después se necesita prueba en dos Android reales. La calidad visual requiere una revisión artística con los recursos de producción, no solo pruebas de código.


## Plan de producción ampliado

Consultar docs/PRODUCTION_FOUNDATION.md para el inventario de sistemas, arquitectura objetivo, pipeline de arte PBR y presupuestos de rendimiento. La presencia de un sistema en el documento no significa que ya esté implementado.


## Limpieza y física — 0.8.9 (build 28)

- Se elimina `main.gd` y su antigua escena raíz `main.tscn`: `project.godot` arranca exclusivamente desde `scenes/main.tscn`, que utiliza `GameManager` y `WorldBuilder` modulares. También se retiran las notas heredadas del ZIP original, que describían una estructura ya sustituida.
- Se centralizan las máscaras en `scripts/core/physics_layers.gd`: `WORLD` para geometría y obstáculos; `PLAYER` para los avatares. Los cuerpos de jugador colisionan con el mundo, no entre sí, evitando que un compañero bloquee el movimiento del otro.
- Los sensores de daño, checkpoint, recogida y meta escuchan explícitamente `PLAYER`; los raycasts de cámara e IK consultan `WORLD`. Se mantienen la autoridad de red y la detección de los avatares remotos.
- Las pruebas de regresión comprueban las capas de jugador, suelo y obstáculo, y verifican las máscaras de checkpoints, objetos y meta.
- No se cambia el formato ni la ubicación del guardado local, el ID de paquete, el certificado Android, el mundo ni las mecánicas. La CI valida el comportamiento automatizado; falta la comprobación táctil y física en dos móviles reales.
