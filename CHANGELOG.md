# Cambios

## 0.8.39 — Rendimiento móvil y locomoción de alta frecuencia (Android build 58)
- El mundo cachea las referencias visuales de objetos, monedas y cristales al construir las regiones. El bucle de 90/120 Hz deja de crear arrays temporales con Dictionary.keys()/values() y de resolver NodePath para cada objeto en cada fotograma.
- La animación visible del rig procedural sigue evaluándose a la frecuencia de presentación. El Skeleton3D espejo/futuro skinning se sincroniza como máximo a 60 Hz y cachea las matrices inversas de descanso para evitar 53 inversiones repetidas por actualización.
- La resolución 3D adaptativa reacciona antes a caídas sostenidas, desciende en pasos pequeños hasta un mínimo acotado del 86% y recupera resolución cuando vuelve el margen. La geometría, los objetos, las sombras, la densidad de vegetación y el HUD 2D no se eliminan ni se desactivan.
- El HUD de diagnóstico muestra la frecuencia actual de pantalla y separa el tiempo total de fotograma, el tiempo de proceso del motor y el coste de física, además de P95/P99 y escala 3D.
- Mantiene los objetivos de dispositivo: 90 FPS para Xiaomi 12X y hasta 120 FPS para pantallas compatibles como Galaxy S26 Ultra. Son objetivos de configuración; el rendimiento sostenido requiere medición térmica y de FPS en los teléfonos reales.
- Añade regresiones para las listas de animación cacheadas, el límite de sincronización del esqueleto espejo, la recuperación de resolución y los nuevos valores de telemetría.
- No cambia los modelos, las proporciones, la geometría ni los rigs de personaje; mantiene los contenidos y la densidad visual.
## 0.8.38 — Alto refresco y animación de locomoción (Android build 57)
- Elimina el techo fijo de 60 FPS y permite hasta 120 FPS en el renderizado.
- Añade perfiles de render: objetivo de 90 FPS para Xiaomi 12X y hasta 120 FPS para Galaxy S26 Ultra; otros Android se ajustan a los modos de pantalla que informa el sistema.
- Solicita a Android el modo de refresco alto mediante AndroidRuntime y WindowManager.LayoutParams.preferredRefreshRate. El sistema puede moderar la frecuencia por temperatura, batería o política del dispositivo.
- Activa la interpolación física global para suavizar la presentación a 90/120 FPS manteniendo simulación, colisiones y red en 60 ticks por segundo.
- Recalibra la distancia de ciclo de la zancada en función de la intención de caminar/correr, para reducir cadencias rápidas y deslizamiento visual.
- Refuerza la articulación de dedos y muñecas, manteniendo flexión independiente de falanges, respuesta al salto y contramovimiento de brazos.
- Ajusta la escala 3D dinámica por presupuesto de frame objetivo, con reducción gradual y recuperación lenta; el HUD permanece a resolución completa.
- Amplía telemetría con FPS objetivo, presupuesto por fotograma, cumplimiento del objetivo y escala 3D.
- No modifica mallas, proporciones ni rigs del personaje, ni reduce contenido del mundo.
- Incluye regresiones para FPS máximo, interpolación y calibración de la cadencia.

## 0.8.37 — Expediciones sin callejones sin salida (Android build 56)
- Al completar una expedición, el progreso, el tiempo, los recuerdos y la medalla se guardan y la partida pasa automáticamente al mundo abierto, sin congelar al personaje ni exigir cerrar una pantalla de resultado.
- El resultado queda resumido en el HUD mientras los controles táctiles siguen activos y el jugador conserva la posición de llegada para continuar explorando.
- Añade un botón táctil persistente «CAMPAMENTO» durante la exploración libre; al acercarse a una estación, el botón de interacción sustituye temporalmente ese acceso para evitar solapamientos.
- Añade «REGRESAR AL CAMPAMENTO» al menú de pausa y la tecla M en teclado. Ambos regresos actualizan el punto de reaparición persistente.
- Las expediciones continúan teniendo su propio guardado y medallas; el estado del mundo abierto se conserva por separado.
- La recuperación de sesión cooperativa convierte también un resultado completado en exploración libre, sin dejar al jugador remoto bloqueado en la meta.
- No modifica los modelos, las proporciones ni los rigs de los personajes; mantiene el mapa, las regiones, las mecánicas y el contenido existente.
- Añade regresiones para la transición automática, los controles no modales, el botón de campamento y la prioridad de las interacciones con estaciones.

## 0.8.36 — Mundo abierto y ciclo de expediciones (Android build 55)
- La aventura nueva comienza en el campamento central, en un modo de exploración libre separado de los estados y medallas de cada expedición.
- El tablón del campamento pasa a ser el punto de entrada a las misiones: el jugador puede explorar, descubrir las cinco regiones y elegir cuándo iniciar cualquiera de las tres expediciones ya jugables.
- Al completar una expedición, se guarda su resultado y el jugador recibe dos opciones: continuar explorando desde donde terminó o regresar directamente al campamento.
- La pantalla de resultado ya no congela la sesión de forma permanente ni obliga a volver al menú; al continuar se restauran joystick, salto, carrera e interacción.
- El mundo libre oculta la línea y plataforma artificiales de meta y desactiva su sensor para evitar completar repetidamente la prueba inicial mientras se explora.
- La partida del mundo abierto conserva su propio inventario, puntos, coleccionables, descubrimientos y punto de reaparición; las medallas de las expediciones se guardan por separado.
- Las sesiones cooperativas, snapshots del servidor y recuperación tras desconexión conservan el modo libre o la expedición activa.
- No se modifican los modelos, proporciones ni rigs de los personajes; se mantienen los contenidos, regiones y pruebas existentes.
- Se incorporan regresiones para el inicio en el campamento, el final de expedición, la reactivación de controles y el retorno al mundo sin menú.

## 0.8.35 — Valle vivo y relieve real (Android build 54)
- Rehace el entorno de la primera expedición con un campo de altura de malla y colisión estática: laderas laterales, crestas fragmentadas y una elevación montañosa en el horizonte, manteniendo el carril central y sus controles.
- Añade una segunda línea de 88 árboles con ramas, copas frondosas compuestas y coníferas diferenciadas, agrupadas en MultiMesh para limitar draw calls.
- Incorpora 260 matorrales, 310 rocas de distintos tamaños y 420 flores con tallos, todos posicionados sobre la nueva topografía.
- Coloca un umbral de piedra como hito visual al fondo del recorrido y mejora la paleta atmosférica diurna y la profundidad de niebla.
- La vegetación, rocas y árboles se agrupan por especie; el terreno usa un único cuerpo estático y no añade cuerpos físicos por cada planta.
- No modifica modelos, proporciones ni rigs de personajes; conserva el contenido y la densidad existente.
- Invalida la caché a esquema 6 e incluye la textura de corteza empaquetada para evitar generación durante el primer arranque.
- Añade pruebas de regresión para relieve, colisión, árboles con ramas, coníferas, vegetación, flores y el nuevo hito.

## 0.8.34 — Renovación visible del escenario (Android build 53)
- Rehace la paleta y las capas de ruido de tierra y caminos para diferenciar suelo compacto, variación mineral y grava fina; invalida la caché antigua para regenerarla en instalaciones existentes y empaqueta las texturas nuevas.
- Incorpora 2.500 matas de vegetación de pradera agrupadas en GPU alrededor del recorrido y en claros del mundo, más 620 fragmentos de grava; no tienen colisión ni sombras dinámicas y no invaden el carril central.
- Rompe las siluetas esféricas perfectas del follaje mediante deformación irregular en GPU, tonos verdes más profundos y menor resolución poligonal compartida, conservando el número de instancias y la animación de viento.
- Sustituye los bloques dorados de las vallas por luminarias octogonales con núcleo cálido, añade refuerzos diagonales a los dos cercados y refuerza el relieve del horizonte con 40 colinas de fondo.
- Cambia el horizonte diurno a una paleta azul atmosférica y recupera contraste entre cielo, suelo y ladera.
- No modifica el modelo, la geometría, las proporciones ni los rigs de los personajes; mantiene los 480 árboles regionales, las instancias de follaje existentes, las colisiones y la calidad gráfica.
- Añade regresiones para la cobertura vegetal, la grava, los faroles, los refuerzos de valla y el nuevo horizonte.

## Corrección de sensores físicos y validación cooperativa
- Desactiva y reactiva los sensores de monedas, hierbas y llaves mediante cambios diferidos, evitando modificar Area3D.monitoring dentro de una señal física.
- Refuerza las pruebas de humo para verificar que los pickups desaparecen, desactivan sus sensores y se restauran correctamente tras un paso de física.
- Sincroniza los dos clientes de la prueba online mediante una barrera compartida: ambos terminan la validación de movimiento y animación antes de desconectarse.
- El servidor consulta el estado de cada WebSocket antes de enviar el estado de recuperación individual, evitando emitir RPC a sockets que ya iniciaron el cierre.
- La prueba de desconexión cooperativa ahora hace salir primero a un cliente y mantiene al otro conectado para verificar la recuperación individual y el aviso de avatar retirado; evita cerrar ambos WebSockets en el mismo instante.
- Las instantáneas de partida aplazadas comprueban que el WebSocket de destino siga abierto antes de enviar datos.
- Aumenta el margen de la prueba multijugador para cubrir la construcción completa del mundo en dos procesos simultáneos y detecta desconexiones remotas sin provocar lecturas de nodos liberados.
- La CI ahora falla explícitamente ante errores de scripts o cambios de monitorización dentro de señales físicas en la prueba de humo.

## 0.8.33 — Mundo más natural y horizonte completo (Android build 52)
- Rehace la respuesta procedural de las texturas de tierra y caminos con escalas de ruido mejor distribuidas, detalle más fino y un nuevo tono terroso; invalida la caché antigua para que todos los dispositivos reciban la misma superficie actualizada.
- Añade una línea de colinas lejanas agrupadas en un único MultiMesh para dar profundidad al horizonte sin colisionadores ni sombras adicionales.
- Sustituye el claro y las cuatro placas cuadradas de bioma por parches irregulares con bordes difuminados; el suelo físico y sus colisiones siguen siendo continuos.
- Da a las copas del bosque cuatro lóbulos irregulares por árbol, con siluetas y tonos más variados, conservando los 480 árboles y sin aumentar las llamadas de dibujo de follaje.
- Integra los rótulos de las estaciones en sus tablones, con mayor tamaño y sin texto flotante orientado a cámara.
- No modifica los modelos, proporciones ni rigs del personaje; no elimina vegetación, contenido, mecánicas ni reduce la calidad gráfica.
- Incluye regresiones para la línea de horizonte, las copas agrupadas y la legibilidad de los tablones.

## 0.8.32 Android — Renovación visual y tercera expedición (build 51)
- Renueva la presentación del mundo: portada por capas, rótulos del campamento corregidos y HUD técnico más compacto.
- Incluye texturas empaquetadas y diferenciadas para terreno, caminos, bosque, montaña, costa, cuevas y piedra.
- Ajusta iluminación, cielo, niebla y contraste; incorpora viento en la vegetación y movimiento ambiental en agua, espuma, hoguera y baliza.
- Añade «El paso del viento» como tercera expedición jugable, con tres recuerdos, checkpoint intermedio y meta en la cumbre.
- Conserva las tres expediciones jugables, el resto del catálogo planificado y todos los sistemas y contenidos existentes.
- Mantiene la clave de firma Android permanente y aumenta versionCode a 51 para actualizar la instalación anterior sin desinstalar ni borrar el progreso.
- No modifica los modelos, la geometría, las proporciones ni el rig de los personajes; no reduce la densidad de vegetación ni la calidad gráfica.

## Expedición jugable 03 — El paso del viento
- Abre como tercera expedición la ascensión por la rampa física existente hasta el faro de señales en la cumbre.
- Sitúa tres recuerdos sobre el recorrido de subida, con punto de control propio en la zona intermedia y meta independiente en la plataforma de la cumbre.
- Integra el nivel en el catálogo, el selector, los objetivos, el cronómetro y el guardado individual/cooperativo.
- Mantiene las otras expediciones en preparación hasta que dispongan de recorrido y objetivos conectados.
- No cambia el modelo, la geometría ni el rig del personaje.

## Expedición jugable 02 — El puente de raíces
- Abre como segundo nivel disponible la ruta del Bosque Antiguo: comienza en el sendero de entrada, incluye tres recuerdos y termina en el manantial oculto.
- Reutiliza el puente transitable, el arco de piedra y los senderos existentes; añade un punto de control físico propio del puente y una salida física en el manantial.
- La selección del tablón cambia el nivel activo para uno o dos jugadores y sincroniza región, salida, coleccionables, objetivos y punto de reaparición desde el anfitrión.
- Cada expedición mantiene su propio guardado, cronómetro, recuerdos, puntuación, inventario y progreso de continuación.
- El menú ofrece continuar la última expedición pendiente; el catálogo deja trece espacios restantes en preparación.
- Añade regresiones para la disponibilidad del catálogo, el selector, la ubicación de los recuerdos, el checkpoint y la meta.
- No toca el modelo, la geometría ni el rig del personaje.

## Pasada visual del mundo — Texturas de bioma, luz y movimiento ambiental
- Sustituye el único acabado arenoso compartido por texturas procedurales independientes de terreno, camino, suelo del bosque, roca de montaña, arena de costa y roca de cueva; todas se empaquetan en el APK y usan caché persistente con esquema nuevo.
- Ajusta escalas UV y rugosidad por material para que el detalle se lea a escala de cada región, sin multiplicar materiales por instancia.
- Recalibra el cielo, la luz solar, el relleno ambiental, la exposición y la niebla para recuperar contraste y profundidad entre regiones.
- Añade movimiento ambiental GPU a las copas, el sotobosque y la hierba manteniendo las instancias y la densidad.
- Rehace el agua de costa con tres ondas suaves, variación cromática y fresnel; la espuma adquiere un movimiento lento por shader.
- Anima la llama y el parpadeo de la luz del campamento y da una pulsación discreta al faro, sin crear luces con sombras adicionales.
- Añade regresiones para la importación de texturas de bioma y la independencia del material del bosque.
- No toca el modelo, la geometría ni el rig del personaje; no reduce densidad, resolución, contenido ni calidad visual.

## Primera pasada de presentación — Portada, carteles y HUD
- La portada incorpora un horizonte de montañas y bosque en capas, con siluetas de pinos y un camino discreto, sin crear una escena 3D adicional.
- La portada resume de forma visible las cinco regiones y los quince descubrimientos.
- Los rótulos largos de los edificios pasan a dos líneas y se colocan delante de sus paneles; los tableros de servicios amplían el área de lectura y adaptan la tipografía.
- Se añaden remates arquitectónicos ligeros a las casas del campamento, sin crear cuerpos físicos nuevos.
- El HUD reduce el ancho de la línea técnica y conserva los percentiles, draw calls, primitivas y memoria en el detalle del propio indicador.
- No se cambian objetivos, controles, inventario, puntuación, colisiones, densidad de vegetación ni contenido de juego.

## 0.8.31 Android — Campamento habitable y primeros hitos del bosque (build 50)
- Amplía el Campamento Central con una casa de expediciones, un taller de herramientas y un puesto de mercado, conservando las tiendas, el refugio, la hoguera, los tablones y el mapa de recuerdos existentes.
- Los edificios tienen paredes físicas separadas y una entrada abierta; techos, rótulos, ventanas y toldos son visuales para mantener el coste de física contenido.
- Añade senderos visibles que conectan la hoguera con la casa de expediciones, el taller y el mercado.
- Convierte mercado y taller en puntos interactivos reales con sensores de proximidad, botón táctil y panel informativo. El comercio con precios, la fabricación y las recetas quedan explícitamente preparados, pero no se simulan como sistemas ya implementados.
- Añade al Bosque Antiguo un puente de raíces transitable con colisión de tablero, un arco de ruinas con pilares físicos y senderos secundarios hacia el puente y el manantial escondido.
- Amplía las pruebas para comprobar edificios, colisiones, estaciones, senderos y paneles interactivos.
- No cambia el aspecto, la geometría ni el rig del personaje; no elimina el mundo abierto, vegetación, regiones, obstáculos ni funciones cooperativas.

## 0.8.30 Android — Exploración del mundo y progresión por regiones (build 49)
- Añade quince puntos de interés descubribles: tres en el campamento, tres en el bosque, tres en las montañas, tres en la costa y tres en las profundidades.
- Cada punto tiene un pequeño hito visual, un área real de proximidad, título y descripción narrativa; descubrirlo lo marca como encontrado y desactiva su activador.
- El Campamento Central incorpora un tablón de expediciones y un mapa de recuerdos físicos, ambos con sensores de proximidad reales y colisión propia.
- Guarda el progreso de exploración en una sección global del perfil. Las ubicaciones encontradas se conservan al iniciar una nueva partida y se sincronizan en el estado cooperativo.
- Añade al HUD un contador de descubrimientos y un aviso temporal con la región, el título y el texto de cada lugar descubierto.
- Al acercarse al tablón se abre el catálogo de cinco regiones y quince espacios de nivel (solo el recorrido inicial está disponible); el mapa abre un diario agrupado por región con hallazgos descubiertos y secretos aún ocultos. Ambos funcionan mediante botón táctil y tecla E.
- Introduce un catálogo de cinco regiones con tres espacios de nivel por región (15 en total). Solo el recorrido inicial existente está marcado como jugable; las otras expediciones quedan planificadas para implementarse después.
- Añade pruebas para la persistencia, la distribución de los quince descubrimientos, los cinco grupos de niveles y la trayectoria vertical del obstáculo móvil.
- No modifica el aspecto, la geometría ni el rig del personaje; no elimina contenido, vegetación, regiones, obstáculos, controles ni funciones cooperativas.

## 0.8.29 Android — Mundo vivo, puerta legible y cámara dinámica (build 48)
- Sustituye el gran panel marrón sin contenido sobre la puerta por un rótulo compacto de madera, con remates y el título JUNTOS integrado en el propio marco.
- Añade movimiento de viento a las copas de árboles frondosos, coníferas y roble antiguo mediante un shader compartido en GPU. Mantiene MultiMesh, densidad, geometría, colisiones y sombras existentes, sin añadir nodos por árbol ni trabajo de animación por CPU.
- Corrige la lectura del obstáculo móvil: ahora oscila en un arco vertical de péndulo, con una variación lateral pequeña, en lugar de girar principalmente sobre el suelo.
- Añade una respuesta de cámara ligada a la velocidad: el campo de visión pasa suavemente de 58° en reposo a 61,5° al correr, sin cambiar la posición ni la distancia de seguimiento.
- La pantalla de victoria indica expresamente que los recuerdos que faltan son opcionales; completar el recorrido no exige recoger los tres.
- Añade regresiones para el rótulo de la puerta, el shader de viento por instancia, la oscilación vertical, el campo de visión por velocidad y el texto de victoria.
- No modifica la apariencia, la geometría ni el rig del personaje; no reduce densidad visual, calidad gráfica, regiones, obstáculos, controles ni funciones cooperativas.

## 0.8.28 Android — Terreno, vegetación, puerta cooperativa y resultados (build 47)
- Diferencia el camino principal del terreno exterior: MainPath utiliza la textura propia del sendero, mientras que el suelo del mundo aumenta el tiling para mostrar detalle a una escala más natural.
- Añade una textura procedural de piedra para los bloques y obstáculos del recorrido, con filtrado anisotrópico.
- Corrige la iluminación de doble cara de las hojas de hierba: ahora cada mata conserva caras delanteras y traseras con normales invertidas, evitando los mechones casi negros vistos en móvil. Se mantienen las 2.800 instancias.
- Suaviza las coníferas laterales con copas esféricas por capas y pequeñas variaciones de giro, manteniendo las mismas 42 instancias de copa.
- Sustituye la gran plancha de la puerta cooperativa por un marco de madera y una hoja de listones abiertos que se eleva cuando los dos pulsadores están activos. La barrera física sigue bloqueando el paso mientras está cerrada.
- Ajusta la iluminación solar y el relleno ambiental para reducir el contraste duro; refuerza la niebla de profundidad para separar mejor el primer plano del horizonte. Se mantienen HDR interno, dos cascadas de sombra, el ciclo día/noche y el bloom.
- Ordena las métricas de rendimiento dentro de un panel translúcido discreto.
- Al completar el nivel, muestra un panel de resultados con rango, tiempo, récord, recuerdos y puntos; oculta los controles de movimiento y bloquea la entrada hasta volver al menú.
- Evita que la actualización periódica de objetivos sobrescriba el mensaje de victoria después de terminar.
- Añade regresiones para textura del camino y piedra, normales de las hojas, diseño/colisión de la puerta, panel de victoria y conservación de la puntuación final.
- No se cambia la apariencia del personaje ni se eliminan regiones, vegetación, obstáculos, controles o funciones cooperativas.

## 0.8.27 Android — Animación, colisión física y luz ambiental (build 46)
- Convierte las vallas laterales en obstáculos físicos abiertos: quince postes y dos travesaños por lado comparten un solo cuerpo estático. Se desplazan ligeramente fuera del borde del carril para evitar que el jugador camine sobre la línea de la valla.
- El jugador conserva la velocidad tangencial al tocar una pared, pero elimina la componente que empuja contra ella. Mejora el deslizamiento por vallas, troncos y rocas sin perder el sistema de escape y recuperación.
- Refina la locomoción con apoyo de talón, transición por la planta y despegue de dedos; aumenta el despeje de los pies al correr y hace más visible el impulso alterno de brazos y muñecas.
- Añade equilibrio aéreo dependiente de la velocidad vertical: brazos y codos responden de forma más clara al salto, la caída y la preparación del aterrizaje.
- Suaviza el contraste de sombras y levanta el relleno ambiental exterior para evitar sombras excesivamente negras; conserva las dos cascadas móviles, el alcance de sombra, HDR interno y bloom contenido.
- Añade regresiones para la colisión real de las vallas, el bloqueo de paso, el rodamiento talón-punta y el despeje de zancada.
- No modifica la apariencia ni la geometría del personaje, y no elimina obstáculos, vegetación, regiones, controles ni funciones cooperativas.

## 0.8.26 Android — Pulido visual del mundo y del personaje (build 45)
- Duplica a 512 × 512 la resolución de las texturas de suelo y camino, añade una capa de grano fino y renueva la caché con esquema 2 para evitar reutilizar texturas antiguas.
- Mejora la hierba de los márgenes: cada instancia conserva tres hojas cruzadas, afiladas y ligeramente curvadas, con movimiento de viento más orgánico; se mantienen las 2.800 matas y el mismo sistema MultiMesh.
- Suaviza la geometría de árboles y arbustos con más detalle de malla y variación de copas, sin reducir la densidad de vegetación.
- Sustituye los dos muros opacos del recorrido por vallas de madera abiertas, manteniendo las referencias del nivel y las rutas transitables.
- Eleva ligeramente la cámara en tercera persona para mantener al jugador más visible entre árboles y vegetación.
- Añade pelo, orejas, ojos, nariz y boca al personaje procedural para que deje de parecer una figura lisa y sin rostro.
- Suaviza algo el relleno ambiental y el filtrado de sombras manteniendo las dos cascadas móviles, el HDR interno, las sombras dinámicas y la densidad visual.
- Añade pruebas para la resolución de texturas, las hojas de hierba, las vallas y los detalles del avatar.
- No elimina regiones, vegetación, obstáculos, controles ni funciones cooperativas.

## 0.8.25 Android — Física natural, puntuación visible, luz realista y rendimiento (build 44)
- Corrige el atrapamiento en árboles: copas frondosas y follaje de coníferas pasan a ser geometría visual no sólida; los troncos y rocas conservan colisión física agrupada.
- Añade una recuperación de seguridad para el jugador: si permanece bloqueado contra geometría pese al impulso de escape, vuelve a la última posición segura en suelo o al último checkpoint.
- Refuerza la legibilidad de las 19 fichas de puntuación con el valor +10 sobre cada ficha; amplía ligeramente el radio de recogida y mantiene el guardado y la sincronización cooperativa de puntos.
- Reduce la exposición, la energía ambiental y la intensidad del bloom; aumenta el umbral de altas luces y ajusta saturación/contraste para recuperar una iluminación menos lavada y más natural.
- Reduce la energía solar y lunar manteniendo el ciclo día/noche, las sombras dinámicas y el HDR interno RGBA16F.
- Mejora la respuesta del regulador de resolución 3D: detecta antes la carga sostenida y recupera de forma gradual para evitar oscilaciones. Conserva el límite mínimo anterior del 88 %; no reduce más la resolución ni elimina geometría o texturas.
- Añade regresiones para recogida real de puntos, HUD, persistencia, ausencia de colisiones en copas, colisión física de troncos, iluminación natural y escala adaptativa.
- Conserva árboles, hierba, densidad visual, regiones, reflejos, controles, animación y modo cooperativo.

## 0.8.24 Android — Colisiones, puntuación, rendimiento e iluminación natural (build 43)
- Añade 19 fichas de puntuación repartidas por el recorrido central, bosque, montaña, costa y profundidades. Cada ficha suma 10 puntos al equipo, se recoge una sola vez y el marcador se conserva al continuar la partida.
- Muestra la puntuación durante la partida y en la pantalla de victoria; los puntos y las fichas recogidas se sincronizan con el servidor cooperativo.
- Añade colisión agrupada para las copas del bosque y el roble antiguo, además de la colisión ya existente de los troncos, para impedir que el personaje salte y se introduzca dentro de los árboles.
- Refuerza el margen del cuerpo físico y la resolución de contactos; incorpora una recuperación suave si el jugador queda empujando contra una pared o árbol sin poder avanzar durante un tiempo.
- Suaviza el aspecto de la iluminación: menos exposición, menos luz ambiental, bloom reducido y menor intensidad de luces locales para conservar detalle en las zonas iluminadas.
- Reduce la resolución del reflejo local del mar y el coste de capturas; el regulador dinámico puede bajar la resolución 3D de forma gradual cuando detecta caídas sostenidas y recuperarla al estabilizarse.
- Refina la animación con pequeños movimientos adicionales de cuello, cabeza y muñecas, además de una respiración algo más visible.
- Añade regresiones para puntuación persistente y cooperativa, fichas, colisión de muros y copas, margen de cápsula, HDR, iluminación y resolución adaptativa.
- Mantiene la vegetación, las regiones del mapa, el contenido cooperativo, los controles y los recursos visuales existentes.

## 0.8.23 Android — HDR interno, reflejos, sombras y animación mejorada (build 42)
- Activa buffers internos de precisión completa RGBA16F en el renderizador móvil y un bloom moderado para luces intensas y materiales emisivos. En Android la salida de pantalla sigue siendo SDR: Godot 4.7 aún no ofrece HDR display output en esa plataforma.
- Añade un ReflectionProbe local de una sola captura para el océano; el agua usa una capa de render separada para evitar autorreflejos y el probe se actualiza periódicamente con el ciclo día/noche, sin capturarse en cada fotograma.
- Mejora la respuesta especular del agua y de los materiales metálicos de la ruta.
- Refina las sombras solares conservando dos cascadas: más alcance cercano, mejor reparto de la primera cascada, sesgo ajustado y suavizado moderado. No se añaden luces con sombras extra.
- Da más presencia a la respiración con expansión visible del pecho en reposo y durante la carrera; mejora el balanceo alterno de brazos, la flexión de codos, muñecas y la torsión de columna.
- Añade pruebas de regresión para buffers HDR, bloom, reflejos locales, sombras, respiración en reposo/carrera y articulación de brazos.
- Mantiene el joystick dinámico nativo de Godot 4.7 introducido en 0.8.22, los controles de escritorio, el cooperativo, el contenido y la densidad visual.

## 0.8.22 Android — Joystick dinámico nativo de Godot 4.7 (build 41)
- Sustituye el stick fijo de móvil por el nodo nativo `VirtualJoystick` de Godot 4.7 en modo dinámico: el control aparece bajo el dedo al tocar cualquier punto de la mitad izquierda de la pantalla y desaparece al soltarlo.
- Configura respuesta analógica con zona muerta del 14 %, recorrido limitado, estilo visual redondeado y zonas de entrada independientes de la cámara.
- Reserva cuatro acciones táctiles separadas para que el joystick móvil no interfiera con teclado ni mando; mantiene la sensibilidad del movimiento, la cámara, el sprint y el salto.
- Conserva el joystick personalizado para escritorio y añade pruebas de entrada analógica, liberación del dedo y multitáctil.
- No se eliminan funciones de juego ni se reduce la calidad gráfica.

## 0.8.21 Android — Sprint explícito y animación corporal más natural (build 40)
- Corrige la velocidad de carrera: el joystick a fondo ya no activa el sprint automáticamente; el botón CORRER aumenta de forma clara la velocidad y cambia la locomoción a carrera.
- Refuerza las pruebas táctiles con dos dedos y añade una regresión para comprobar marcha a joystick completo, activación del sprint y vuelta a la marcha.
- Mejora la coordinación corporal con seguimiento escalonado entre columna, clavículas, hombros, codos y muñecas, evitando que el tren superior se mueva como una sola pieza.
- Anima por separado las falanges proximal, media y distal, con flexión y apertura diferenciadas para cada dedo y un retardo sutil a lo largo de la mano.
- Corrige la simetría anatómica de ambas manos: los pulgares quedan orientados hacia el centro del cuerpo.
- Conserva las cadenas de huesos, la IK de piernas, los contactos del pie, las funciones de juego y la calidad gráfica; no se reduce contenido ni nivel de detalle.

## 0.8.20 Android — Multijugador estable y recuperación ante desconexiones (build 39)
- Corrige el desplazamiento lateral de animación: el balanceo procedural se aplica a la pelvis y ya no sobrescribe la posición mundial interpolada del avatar remoto.
- Cierra las sesiones de prueba WebSocket separando antes el peer de MultiplayerAPI, sondeando el handshake hasta STATE_CLOSED y exigiendo CLEAN/PASS para los dos clientes en CI.
- Añade una cola de snapshots remotos con 85 ms de retardo de interpolación, interpolación angular de orientación y extrapolación limitada a 40 ms; teletransportes y reapariciones se aplican como correcciones inmediatas.
- Separa el render del avatar remoto de la posición física replicada: el root conserva los datos de red y el rig visible sigue una trayectoria suavizada a la frecuencia de pantalla.
- Conserva posiciones y velocidades como replicación continua no fiable a 30 Hz; anima estado, salud y cambios discretos mediante sincronización fiable solo al cambiar.
- Reduce la cola máxima de paquetes WebSocket de 256 a 64 para limitar la latencia acumulada si el receptor se retrasa.
- Si se desconecta el compañero, la partida permanece abierta y permite continuar en modo individual sin perder checkpoint, coleccionables ni inventario, tanto en LAN como con servidor dedicado.
- Si vuelve a entrar el compañero, se recupera el modo cooperativo sin borrar el progreso acumulado.
- Si desaparece el anfitrión LAN, el cliente superviviente intenta convertirse automáticamente en el nuevo anfitrión y conserva posición y estado del mundo; muestra la nueva IP para que el otro jugador pueda volver a entrar.
- Si cae un servidor online, el cliente continúa localmente en vez de volver al menú.
- Añade pruebas de interpolación, modos de replicación y estabilidad del avatar renderizado. Android pasa a 0.8.20/build 39; iOS no se modifica.

## 0.8.19 Android — Jerarquía anatómica, IK suavizada y cámara física (build 38)
- Reorganiza el rig de 53 huesos como cadenas anatómicas continuas: pelvis → columna inferior → columna → columna media → columna superior → cuello → cabeza; clavículas → brazos → antebrazos → muñecas; caderas → piernas → tobillos → pies.
- Corrige los puntos de unión y conserva las posiciones globales de torso y cabeza al cambiar su jerarquía; los brazos superiores pasan a depender de sus clavículas.
- Añade una validación de jerarquía real en el informe del esqueleto y pruebas de padres de hueso para columna, cabeza y brazo.
- Suaviza la resolución angular de la IK de piernas dentro del paso físico para evitar cambios bruscos en cadera, rodilla y tobillo manteniendo el anclaje de los pies.
- Refuerza el CharacterBody3D para terreno irregular: margen de contacto 0,015 m, 8 iteraciones de deslizamiento, snap de 0,30 m y pendiente máxima de 45°.
- Conecta el seguimiento de cámara con la normal de apoyo y la velocidad vertical del jugador; suaviza el objetivo, aumenta el barrido volumétrico a una consulta de 30 Hz y amplía el despeje esférico a 0,22 m.
- No se eliminan huesos, animaciones, contenido ni funciones. No se reducen densidad ni calidad gráfica. El avatar sigue siendo procedural hasta integrar la malla humana con skinning definitivo.
- Android se actualiza a 0.8.19/build 38. iOS permanece intacto en 0.8.15/build 34.

## 0.8.18 Android — Rig humanoide ampliado y articulación avanzada (build 37)
- Amplía el esqueleto runtime de 42 a 53 huesos: añade segmento medio de columna, falanges intermedias en los ocho dedos largos y articulaciones distales adicionales en ambos pies.
- La columna superior pasa a una jerarquía de tres segmentos; cuello, cabeza, clavículas y brazos siguen el bloque torácico con retraso aditivo.
- Las manos incorporan flexión por falange, apertura lateral y perfiles diferenciados por dedo; la pose varía con reposo, carrera, salto y reacción al impacto.
- Los pies añaden una articulación distal visible para acompañar el despegue y la absorción del apoyo.
- Los giros a baja velocidad añaden pivote progresivo de caderas y tobillos para evitar que solo rote el torso.
- Se amplían las regresiones para contar y comprobar las articulaciones nuevas, verificar sus poses y mantener el rig enlazado.
- No se cambia la cápsula física, la red, los controles, el contenido ni la densidad visual. No se modifica el preset iOS, que permanece en 0.8.15/build 34.
- El rig sigue siendo procedural y no sustituye un modelo humano GLB con skinning y clips profesionales; el coste y la sensación visual deben validarse en Android físico.


## 0.8.17 Android — Contacto de pies, audio 3D y sincronización de impacto (build 36)
- La IK guarda tanto la posición como la normal real de apoyo de cada pie cuando entra en fase de contacto; los tobillos ajustan pitch y roll respecto al terreno, sin añadir raycasts continuos.
- Cada aterrizaje de zancada emite un evento de pisada con intensidad y lado. AudioManager reutiliza dos muestras WAV procedurales y crea emisores AudioStreamPlayer3D posicionales, también para los pasos del jugador remoto.
- La reacción al daño se separa de animation_state y se replica como una capa aditiva con peso y lado. Ya no sustituye Jump/Fall/Walk/Run ni altera el cálculo de apoyo remoto.
- Se añaden regresiones de normales, eventos de pisada, recursos de audio 3D, esqueleto remoto y replicación de la reacción al daño.
- Android continúa como única plataforma activa; iOS conserva la versión 0.8.15 / build 34.


## 0.8.16 Android — Rig humanoide ampliado y animación procedural avanzada (build 35)
- Se crea un Skeleton3D real con una jerarquía ampliada de 42 huesos: pelvis, columna segmentada, cuello, cabeza, clavículas, brazos, antebrazos, muñecas, falanges de ambas manos, piernas, tobillos y dedos de los pies.
- El rig visible conserva sus nodos y cadenas de articulación existentes; el nuevo esqueleto refleja las poses locales para preparar futuras mallas con skinning sin sustituir el avatar actual.
- Se añaden muñecas, cinco dedos articulados por mano con dos falanges, clavículas visibles y articulación de los dedos de los pies.
- La locomoción incorpora anticipación de salida, absorción de frenada, flexión de dedos, control de muñecas, toe-off, columna segmentada y reacción al daño.
- El estado Hit se replica junto con los estados de locomoción existentes para que el segundo jugador también vea la reacción.
- Se amplían las pruebas para verificar jerarquía ósea, sincronización de poses y nuevos canales de animación. No se elimina contenido ni se reduce la calidad.
- Android es la plataforma activa de esta iteración. iOS permanece aparcado en 0.8.15; no se ha cambiado su preset ni su versión.


## 0.8.15 — Preparación escalonada del mundo (build 34)
- El mundo ya no se construye entero en un único bloqueo antes del primer fotograma: se reparte en etapas y cede tiempo al motor entre las regiones.
- El bosque grande, sotobosque, montañas, laderas, costa y hierba generan sus instancias por bloques, con pausas breves entre lotes para mantener la interfaz viva.
- Aparece una pantalla de carga con progreso real por etapa. El menú permanece oculto hasta terminar la iluminación, los árboles, la vegetación y las colisiones.
- La construcción finaliza con una señal explícita de mundo listo; las pruebas de juego y los clientes multijugador esperan esa señal antes de interactuar.
- Se conserva el contenido, el número de instancias y la calidad visual. La carga escalonada reduce los picos de trabajo, pero los FPS y el tiempo total de arranque deben medirse en móviles reales.


## 0.8.14 — Caché persistente de recursos del mundo (build 33)
- Las texturas procedurales del suelo y los caminos se generan durante la compilación y se incluyen dentro del APK/paquete de la aplicación, listas desde la primera instalación.
- En el primer uso se copian al almacenamiento privado (`user://cache/world`); en siguientes arranques se recuperan desde disco, evitando repetir el cálculo de ruido y píxel a píxel.
- La caché comprueba resolución y formato, reconstruye mipmaps para el renderizador activo y regenera automáticamente archivos ausentes o inválidos.
- Se mantiene una copia en memoria durante la sesión para evitar lecturas y conversiones repetidas.
- No requiere conexión, no descarga recursos y no elimina contenido, densidad visual ni calidad. El tamaño ocupado adicional es pequeño y se limita a las texturas cacheadas.
- Añade una regresión que verifica creación, persistencia y recuperación desde disco. El ahorro de tiempo real debe medirse en dispositivos físicos; no se atribuyen mejoras de FPS sin mediciones.


## 0.8.13 — Despeje volumétrico de cámara (build 32)
- La cámara sustituye el rayo puntual por un ShapeCast3D con esfera de radio 0,18 m, máscara WORLD y un solo resultado.
- La consulta conserva el muestreo espaciado (75 ms), excluye el cuerpo del jugador y mantiene el margen controlado para limitar el coste.
- Al detectar una obstrucción, la cámara reduce distancia más deprisa para evitar permanecer detrás de paredes; recupera su distancia preferida mediante interpolación suave cuando el recorrido queda libre.
- La prueba de regresión comprueba el volumen, radio, máscara, margen y límite de resultados. La cámara alrededor de paredes reales requiere validación visual en móvil.
- La validación Android obtiene versión y código esperados directamente del preset de exportación, evitando que el workflow quede fijado a una versión anterior.

## 0.8.12 — Cumbres, estructuras y ciclo ambiental (build 31)
- Las 38 cumbres de montaña tienen colisión agrupada en una sola malla estática; se conserva el corredor de subida y se comprueba su separación respecto a la rampa.
- Las tres tiendas principales, la base del mirador de montaña y el fuste del faro reciben colisiones físicas simplificadas.
- Las tiendas usan una malla cóncava sencilla; mirador y faro usan cilindros físicos ligeros, sin colliders por pieza visual.
- El ciclo de día/noche refresca cielo, ambiente y niebla a 2 Hz (intervalo de 0,5 s), coherente con la cadencia descrita en la auditoría.
- No se cambia el número ni la forma de los meshes visibles, las sombras, la densidad de vegetación o las regiones. Se añaden regresiones para cumbres, corredor de rampa, estructuras y frecuencia.
- La CI cubre parseo y lógica; la navegación real alrededor de estas estructuras requiere prueba en dispositivo.

## 0.8.11 — Colisión natural agrupada por regiones (build 30)
- Los 28 troncos de la arboleda junto al camino y sus 18 rocas laterales quedan representados por una única colisión estática.
- Las 160 rocas de las estribaciones de montaña reciben colisión aproximada de bajo poligonaje.
- Las 64 rocas de la costa también bloquean físicamente el paso.
- Los tres conjuntos usan una sola malla cóncava por región y las capas WORLD/PLAYER; no se crean nodos físicos por roca o árbol.
- El renderizado MultiMesh, las densidades, el material y las sombras de las piezas visuales no se alteran. Hierba, arbustos, copas y troncos caídos continúan sin colisión para preservar rutas libres.
- Smoke tests comprueban las mallas agregadas, sus vértices mínimos y las máscaras. La navegación en móvil aún necesita prueba física.

## 0.8.10 — Colisión física agrupada del bosque (build 29)
- Los 480 troncos del bosque y el tronco del roble antiguo incorporan colisión estática real.
- La colisión se construye como una única malla cóncava de bajo detalle dentro de un solo StaticBody3D; el renderizado MultiMesh, las copas, los arbustos y la densidad visual no cambian.
- Las capas físicas se mantienen explícitas: el collider del bosque pertenece a WORLD y detecta PLAYER.
- Añade una regresión que verifica la geometría agregada y evita volver a introducir cientos de cuerpos físicos independientes.
- La prueba automatizada valida el recurso de colisión, pero el recorrido entre árboles requiere comprobación táctil en móvil.

## 0.8.9 — Capas físicas y limpieza del proyecto (build 28)
- Introduce un contrato único de capas `WORLD` y `PLAYER` para los cuerpos, sensores y raycasts.
- Los dos avatares cooperativos dejan de colisionar entre sí, pero siguen chocando con el suelo y los obstáculos; checkpoints, objetos, daño y meta detectan la capa de jugador.
- Añade regresiones para las máscaras de colisión de jugador, terreno, obstáculo y sensores.
- Retira el prototipo `main.gd`, su escena raíz `main.tscn` y las notas heredadas del ZIP original. La aplicación conserva una sola escena de entrada modular.
- Mantiene la identidad y el certificado Android de 0.8.8 y no modifica los datos guardados.

## 0.8.8 — Sprint fiable, locomoción, física e iluminación (build 27)
- CORRER se captura de forma explícita desde el mismo enrutador táctil que el joystick y SALTAR. Se admite un dedo para moverse y otro para activar/desactivar el sprint; levantar el dedo no cancela el modo.
- La carrera se reconoce con velocidades intermedias de sprint y la pose del torso/brazos responde al estado Run, mientras la cadencia continúa basada en la distancia realmente recorrida.
- Ajusta la respuesta de aceleración en sprint y refina el blend de zancada para evitar que un sprint parcial conserve una pose visual de marcha.
- Elimina colisionadores de suelo coplanares duplicados: WorldGround permanece como suelo físico continuo; MainPath y las plazas se conservan como overlays visuales. Ajusta margen seguro y floor snap de la cápsula.
- Mejora el balance solar/ambiente, corrección de contraste y saturación, y definición/alcance de sombras sin activar SSAO, GI ni niebla volumétrica en el renderer móvil.
- Añade una prueba de integración que simula los toques reales de CORRER con el joystick mantenido, mide el incremento de velocidad y verifica el retorno a marcha.
- El personaje sigue usando un rig geométrico procedural, no un Skeleton3D/GLB final. La mejora de animación no sustituye un modelo y clips de producción.

## 0.8.7 — Cámara invertida y calidad adaptativa (build 26)
- Invierte los ejes horizontal y vertical de cámara tanto en el deslizamiento táctil como en el stick derecho, manteniendo el mismo comportamiento en ambos métodos de control.
- Añade regulación adaptativa de resolución 3D con umbrales estables: baja en pasos pequeños cuando el tiempo de fotograma supera el presupuesto y recupera resolución cuando vuelve el margen. La interfaz 2D conserva su resolución.
- Mejora la lectura del terreno y los caminos mediante filtrado anisotrópico 4x y mipmaps, sin añadir mallas, instancias ni draw calls.
- Conserva el renderizador Mobile, la geometría, la vegetación, las sombras de dos cascadas y el límite de 60 FPS. No se afirma una mejora medida en móvil hasta probar el APK en dispositivos reales.

## 0.8.6 — Recuperación de instalación Android (build 25)
- Publica el APK con una identidad Android nueva y permanente: `com.juntoscoop.game.preview`. Evita el conflicto de firma al intentar actualizar directamente la instalación antigua 0.8.2/0.8.5.
- Instala como una segunda aplicación junto a la anterior; no exige desinstalar Juntos antiguo ni borra sus datos locales. El progreso privado de la instalación anterior permanece dentro de esa aplicación y no se copia automáticamente a la nueva.
- Mantiene la clave de firma permanente SHA-256 ya fijada. Las siguientes versiones deben conservar tanto este identificador de paquete como el certificado para actualizarse normalmente.
- Conserva los cambios de 0.8.5: botón CORRER nativo de alternancia, locomoción procedural suavizada y optimización selectiva de sombras/cielo sin eliminar contenido.

## 0.8.5 — Controles nativos, animación y coste de sombras (build 24)
- Sustituye la detección manual del botón CORRER por un botón nativo de alternancia de Godot. Android/iOS reciben el toque por el sistema GUI; el sprint permanece activo al levantar el dedo y se desactiva con otro toque.
- Añade seguimiento amortiguado del torso, pelvis, cabeza, hombros y codos para separar el movimiento de cadera, pecho y brazos y reducir la rigidez del rig procedural.
- Conserva las zancadas ligadas al desplazamiento real y el IK de apoyo; la mejora es secundaria y no cambia la cápsula física ni el movimiento de red.
- Reduce el alcance de las dos cascadas solares a 38 m alrededor de la cámara y desactiva la proyección de sombras de copas y sotobosque instanciados. Los troncos, el terreno y los elementos principales mantienen sombras dinámicas.
- Reduce a 1 Hz la actualización del cielo y la iluminación ambiental del ciclo de 30 minutos, sin cambiar la duración del día ni retirar la iluminación dinámica.
- Añade regresiones para la ruta nativa del botón de sprint, velocidad de carrera, transiciones del rig y presupuesto de sombras.
- No se eliminan mecánicas ni se reduce la densidad de vegetación. El personaje sigue siendo provisional y procedural; para animación de nivel de producción se necesita un modelo GLB con esqueleto y clips profesionales.

## 0.8.4 — Controles, animación y luz móvil (build 23)
- Convierte CORRER en un interruptor táctil: un toque activa el sprint y otro lo desactiva; soltar el dedo ya no cancela la carrera.
- Prioriza los botones de acción sobre el joystick al resolver toques, evitando que el stick capture el botón de sprint en pantallas estrechas.
- Recalibra la cadencia de marcha/carrera según la distancia real, alarga el apoyo de cada pie y añade más recorrido de zancada, rebote suave, respiración, contrapeso de torso y movimiento secundario de brazos y cabeza.
- Reduce de 10 Hz a 2 Hz la recomputación del ciclo solar y del cielo procedural; el movimiento del sol sigue siendo imperceptible por la escala de 30 minutos.
- Ajusta contraste de luz ambiente, intensidad solar y suavidad de sombras manteniendo dos cascadas dinámicas y la densidad visual.
- Añade regresiones para sprint por toque rápido y nueva cadencia de locomoción.
- No elimina mecánicas ni recursos. El personaje continúa siendo un rig procedural provisional; para realismo de producción siguen pendientes el modelo GLB y los clips de animación definitivos.

## 0.8.3 — Firma Android persistente (build 22)
- Establece una clave de firma fija para todas las compilaciones Android de vista previa y valida su SHA-256 antes de exportar y sobre el APK terminado.
- GitHub Actions deja de generar claves sustitutas: si faltan los secretos o el certificado no coincide, la compilación se detiene antes de publicar un APK incompatible.
- Añade limpieza de la clave temporal en el runner y documentación de custodia y recuperación.
- No cambia mecánicas ni contenido del juego; es una actualización técnica de firma y empaquetado.
- Requiere una migración única de instalación porque no se pudo recuperar el keystore temporal de 0.8.2; consulta docs/ANDROID_SIGNING.md.

## 0.8.2 — Paquete integrado (build 21)
- Publica la integración consolidada de Juntos 0.8.1 como una nueva versión de paquete Android/iOS, con versionCode/build 21 para permitir actualizar sobre la build 20.
- Conserva las funciones de juego, sombras dinámicas de dos cascadas, ciclo día/noche, física, locomoción, cooperativo y mundo de la 0.8.1 sin recortar contenido ni calidad.
- Esta revisión es de integración y empaquetado: no afirma nuevas funciones jugables frente a 0.8.1.
- La CI debe validar esta build; la prueba en dispositivos físicos sigue siendo necesaria.


## 0.8.1 — Ciclo día/noche y luz dinámica
- Añade un ciclo solar continuo de 30 minutos por día de juego, con salida, cenit y puesta de sol graduales.
- Actualiza la dirección y energía del sol, el cielo procedural, la iluminación ambiental y la niebla; mantiene sombras dinámicas en dos cascadas.
- Añade relleno lunar nocturno sin sombras para evitar un segundo mapa de sombras en móviles.
- Actualiza Android/iOS a 0.8.1 (build 20), sin retirar contenido ni reducir la densidad visual.

## 0.8.0 — Rendimiento, animación, física e iluminación
- Corrige un fallo de presentación cooperativa: los avatares remotos ahora actualizan su locomoción procedural a partir de la posición, velocidad y estado replicados; antes el controlador de animación solo avanzaba en el jugador propietario.
- Aumenta la frecuencia de sincronización de transformaciones de 20 a 30 Hz para reducir el salto visible entre actualizaciones de red.
- Añade salto de altura variable: una pulsación corta corta la subida y mantener el botón modula la gravedad durante una ventana limitada.
- Ajusta aceleración, frenada y control en el aire para dar más inercia al movimiento; estabiliza el apoyo en pendientes con velocidad constante, ajuste de suelo y un límite de inclinación más estricto.
- Reduce la reconstrucción repetida de excepciones del raycast de cámara y mantiene un objetivo de cámara continuo entre consultas de oclusión.
- Recalibra la iluminación móvil: luz direccional cálida, sombras en dos cascadas, relleno ambiental menos plano, tonemapping filmic y niebla de profundidad más sutil.
- Añade P99 al monitor de frame time y muestra media/P95/P99/pico en las métricas.
- Amplía las pruebas para salto variable, animación remota, apoyo en pendientes, sombras, tonemapping y percentiles.
- No añade contenido decorativo ni elimina mecánicas; mantiene el renderizador Mobile y la densidad visual.
- Actualiza Android/iOS a 0.8.0 (build 19).

## 0.7.0 — Más vida en los cuatro biomas
- El bosque sube de 320 a 480 árboles regionales agrupados; cada árbol usa copas compuestas para romper la repetición visual.
- Añade 720 arbustos de sotobosque y 32 troncos caídos, todos agrupados en MultiMesh y sin colisiones decorativas.
- Añade 160 rocas de transición en las estribaciones de montaña, sin invadir el corredor físico de ascenso.
- Incorpora 104 parches de espuma para hacer más legible la línea de costa.
- Añade 34 estalagmitas y 34 estalactitas en las profundidades, manteniendo despejado el centro del túnel.
- Amplía las pruebas de regresión para verificar cantidad de vegetación, detalles de montaña, costa y cueva.
- Mantiene el mundo único de 1.200 × 1.200 metros, el campamento, las rutas, los sistemas cooperativos y el renderizador Mobile.
- Actualiza Android/iOS a 0.7.0 (build 18).

## 0.6.0 — Gran territorio de exploración
- Amplía el mundo continuo de 520 × 520 a 1.200 × 1.200 metros, manteniendo el campamento central, los cuatro biomas y el circuito cooperativo en la misma escena.
- Aleja y amplía bosque, montañas, costa y profundidades; las rutas desde el campamento son más largas y anchas para que los biomas se sientan como destinos y no como decorados pegados al recorrido.
- Aumenta el bosque regional a 320 árboles instanciados en MultiMesh y añade el Roble Antiguo como referencia visual.
- Amplía la cordillera a 38 cumbres, añade una rampa física ascendente y un mirador con baliza en la cima.
- Extiende el océano y la línea rocosa; incorpora un faro como hito de orientación.
- Alarga la cueva y abre una galería lateral con suelo, paredes y techo físicos.
- Amplía el plano lejano de la cámara y ajusta la niebla de profundidad al nuevo alcance sin reducir la calidad del renderizador Mobile ni retirar sistemas existentes.
- Amplía las pruebas de regresión para tamaño del mapa, separación de biomas, densidad de vegetación, ascenso de montaña, faro, galería y alcance de cámara.
- Incrementa Android/iOS a 0.6.0 (build 17).

## 0.5.0 — Un mundo continuo para explorar
- Amplía el escenario de una pista lineal a un territorio continuo de 520 × 520 metros, con un único suelo de colisión compartido.
- Sitúa un campamento central con refugios y hoguera iluminada como punto de orientación y reunión.
- Conecta mediante cuatro rutas el bosque, las montañas, la costa y la entrada a las profundidades; no hay cambio de escena entre regiones.
- Añade un bosque regional de 128 árboles agrupados con MultiMesh, cumbres montañosas instanciadas, superficie oceánica animada, rocas de costa y una sala de cueva con techo y paredes con colisión.
- Amplía el plano de visión y la niebla de profundidad para que la cámara pueda mostrar el nuevo territorio.
- Conserva el recorrido cooperativo anterior, sus pulsadores, puerta, obstáculos, coleccionables, checkpoints y meta dentro del mismo mundo.
- Añade pruebas de regresión para la escala del mapa, el suelo continuo, las cuatro rutas y los elementos principales de cada región.
- Incrementa Android/iOS a 0.5.0 (build 16).

## 0.4.6 — Física corporal y animación natural
- El ciclo de zancada se sincroniza con la distancia horizontal que realmente recorre el cuerpo después de resolver `move_and_slide()`; no hace correr los pies cuando la cápsula no se mueve.
- Aceleración longitudinal y lateral calculadas en el marco local del personaje para inclinar torso y pelvis en aceleraciones, frenadas y giros.
- Anticipación de salto con compresión de pelvis, aterrizaje amortiguado y pequeños impulsos de contacto por pie.
- IK de dos segmentos conserva exactamente el punto de apoyo del pie; la compresión corporal absorbe los impactos sin forzar ángulos de rodilla que desplacen el tobillo.
- El rig se actualiza después de resolver la física y cambiar el estado de animación, evitando un fotograma de retraso en salto y aterrizaje.
- Pruebas nuevas para sincronización de zancada por desplazamiento, quietud sin ciclos de pie, inclinación al acelerar y frenar, anticipación de salto y compresión de aterrizaje.

## 0.4.5 — Responsive controls
## 0.4.5 — Responsive controls
- Joystick analógico con zona muerta más precisa y curva de respuesta para dosificar mejor la marcha.
- Movimiento relativo a la orientación independiente de la cámara; giro del personaje más inmediato y frenada más firme.
- Botón de sprint independiente, cámara táctil por arrastre y entrada de mando con stick izquierdo y derecho.
- Acciones de salto, sprint, movimiento y cámara organizadas en un InputMap común para ampliar los controles sin duplicar la locomoción.
- Pruebas de precisión del joystick, direcciones relativas a cámara, sprint, cámara táctil, multitáctil y cooperativo.

## 0.4.4 — Natural realism pass
- Bosque con siluetas diferenciadas de árboles frondosos y coníferas, con variación determinista de escala y follaje mediante MultiMesh.
- Suelo y camino con texturas procedurales sin costuras y varias escalas de detalle; se conservan materiales compartidos y renderizado móvil.
- Luz exterior cálida, sombras algo más suaves y niebla de profundidad más sutil para mejorar la lectura de la distancia.
- Cámara de tercera persona más baja y cercana, con encuadre detrás de la dirección del personaje y detección de obstáculos existente.
- No se eliminan sistemas de juego, colisiones, objetos ni densidad de vegetación lateral.

# Changelog

## 0.4.3-natural-forest-pass — menú, sistemas de juego y entorno
- Consolida el menú principal visual y navegación por pantallas para Jugar, Multijugador y Ajustes.
- Añade inventario inicial y tracker de objetivos conectados a los recuerdos, puerta, sesiones y meta.
- Incorpora bancos de suelo de bosque, variación por instancia, 2.800 briznas agrupadas con viento y niebla ligera.
- Mantiene la calidad del renderizador Mobile y evita crear nodos/colliders por brizna.
- No se declara fotorrealismo: el personaje humano final, árboles escaneados y texturas PBR fotográficas siguen pendientes.


## 0.4.3-natural-forest-pass — atmósfera y vegetación agrupada
- Añade suelo de bosque a ambos lados del camino para integrar las barandillas con el entorno.
- Añade 2.800 instancias de hierba agrupadas en un único MultiMesh, con un shader de viento sutil y sin sombras individuales.
- Añade variación de tintes en troncos, copas y rocas manteniendo los árboles y rocas en lotes MultiMesh.
- Ajusta la iluminación ambiental para recibir luz del cielo y añade niebla de profundidad suave, sin niebla volumétrica.
- Amplía las pruebas para verificar densidad de hierba, bancos de suelo y atmósfera.
- Este pase mejora la naturalidad del escenario existente; no sustituye todavía los modelos humanos, árboles escaneados ni texturas PBR fotográficas que faltan para fotorrealismo.


## 0.4.2-inventory-objectives — inventario y objetivos conectados
- Añade un servicio de inventario extensible con catálogo, acumulación, consumo, límites de stack y snapshot.
- Reconstruye el inventario de recuerdos a partir de los coleccionables guardados y de los snapshots de sesión.
- Añade un gestor de objetivos con progreso, finalización, restauración y orden cooperativo/individual.
- Conecta recogidas, apertura de puerta, snapshots y victoria a los objetivos e inventario.
- Añade pruebas de regresión para cantidades, consumo, progreso de misión y reconstrucción de estado.

## 0.4.1-modern-menu — menú principal rediseñado
- Sustituye la pantalla inicial cargada de botones y campos técnicos por una portada visual con una acción principal JUGAR y accesos secundarios MULTIJUGADOR y AJUSTES.
- Mueve continuar/nueva partida, conexión por Wi-Fi y conexión online a pasos separados y fáciles de entender.
- Añade una portada con jerarquía visual, paleta de color, fondo atmosférico, paneles y botones táctiles de alto contraste.
- Añade un diseño adaptable entre orientación horizontal y vertical.
- Añade controles accesibles para sensibilidad del joystick y respuesta de cámara desde el menú.
- Amplía las pruebas para verificar navegación de páginas y que los campos de red no saturen el inicio.


## 0.4.0-game-systems-foundation — perfil, progreso y ciclo completo de nivel
- Completa la salida del HUD con tiempo de partida, récord, progreso y rango de finalización.
- Corrige la sincronización del cronómetro autoritativo en el servidor dedicado y en los snapshots de clientes que se incorporan tarde.
- Evita que el servidor dedicado escriba un perfil local como si fuera el perfil del jugador.
- Añade `GameProfile` como autoload con guardado local versionado.
- Guarda ajustes de sensibilidad del joystick y respuesta de cámara.
- Añade nueva partida y continuar desde el menú.
- Añade dos zonas físicas de checkpoint y respawn desde la última posición guardada.
- Persiste recuerdos recogidos y tiempo de la partida para poder reanudar el recorrido.
- Añade cronómetro, mejor marca, registro de intentos/completaciones y rango al terminar.
- Añade ajustes de movimiento/cámara en el menú de pausa.
- Reduce la frecuencia de comprobación forzada de obstáculos de cámara sin quitar el suavizado.
- Amplía las pruebas CI para perfil, progreso, checkpoints, configuración y recuperación.
- Documenta el pipeline necesario para pasar de la maqueta low-poly a personajes y entornos de producción. No se declara fotorrealismo: los modelos y clips definitivos siguen pendientes.

## 0.3.2-world-systems-and-posture — postura, pulsadores y meta funcionales
- Eleva la pelvis y ajusta la cápsula de colisión y la posición del pie para alinear mejor la longitud de la pierna con el apoyo; reduce la flexión permanente de rodillas en reposo.
- Reduce la elevación del pie y acorta el paso provisional para transiciones menos exageradas.
- Los pulsadores ahora muestran claramente cuándo están pisados, con luz y movimiento propios; el estado se replica a ambos jugadores sin enviar mensajes redundantes cada fotograma.
- La meta dispone de un área física de llegada; la victoria deja de depender solo de cruzar una coordenada global.
- El obstáculo móvil sincroniza su transform con la física para mantener la colisión junto a la barra visible.
- El personaje continúa siendo provisional; se mantiene pendiente la integración de un GLB humanoide con animaciones reales.

## 0.3.1-grounded-motion-camera-preview — zancada por distancia y cámara con colisión
- Sincroniza la fase de marcha con la distancia recorrida.
- Añade apoyo de pie aproximado y consulta del suelo solo al comenzar el apoyo.
- Ejecuta el IK en el ciclo de física.
- Añade resolución de obstáculos para la cámara de tercera persona.

