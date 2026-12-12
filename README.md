# Juntos

Juntos es una aventura cooperativa 3D para dos personas. Android es la única plataforma de desarrollo y pruebas activa en esta fase. La versión iOS permanece aparcada en 0.8.15: no se está generando una nueva IPA ni una publicación de TestFlight. El juego mantiene el modo práctica, la partida LAN y la conexión online mediante servidor dedicado WebSocket seguro.

## Contacto de pies y audio 3D Android — 0.8.17

El IK conserva el punto y la normal del suelo en cada apoyo y ajusta la orientación de los tobillos en rampas. Las transiciones de contacto emiten pisadas con intensidad y lado; AudioManager reutiliza dos muestras procedurales y reproduce cada paso en 3D con atenuación. El daño se replica como una capa aditiva independiente, por lo que un impacto no reemplaza el estado de salto, caída, marcha o carrera. iOS permanece aparcado en 0.8.15.

## Rig humanoide Android — 0.8.16

El avatar procedural incorpora un Skeleton3D con 42 huesos y cadenas adicionales para cuello, columna, clavículas, muñecas, dedos de las manos y dedos de los pies. El sistema mantiene el rig y las animaciones anteriores y suma capas de anticipación, frenada, toe-off y reacción al daño. El Skeleton3D refleja las poses del rig actual y queda preparado para integrar más adelante un modelo skinned. Android es la plataforma de desarrollo activa; la versión iOS permanece aparcada en 0.8.15.

## Arranque por etapas — 0.8.15

El mundo se construye progresivamente por regiones y grupos de instancias. Una pantalla de carga muestra el avance y bloquea el acceso al menú hasta que estén listos el escenario, la iluminación, la vegetación y las colisiones. Así se evitan los bloqueos largos de construcción en un único tramo y se mantiene todo el contenido y su densidad visual. El tiempo total y los FPS necesitan validación en móviles reales.

## Recursos persistentes — 0.8.14

Las texturas procedurales de terreno y caminos se generan durante la compilación y quedan incluidas en el APK. En la primera ejecución se copian a la caché privada del teléfono; los siguientes arranques las recuperan desde disco, reconstruyen mipmaps y las mantienen en memoria durante la sesión. No dependen de Internet ni se descargan durante la partida. El tamaño añadido es pequeño y no modifica la calidad ni la densidad visual. El ahorro real de arranque debe medirse en dispositivos físicos.

## Estado real de esta rama

- Modo práctica individual.
- Partida LAN por ENet/UDP 7777 cuando ambos móviles están en la misma Wi-Fi.
- Cliente online por WebSocket seguro `wss://`, con código privado.
- Servidor dedicado Godot para una sala privada de hasta dos jugadores.
- Menú principal simplificado con una acción clara para jugar; práctica/continuar, LAN, online y ajustes aparecen en pantallas secundarias.
- Mundo continuo de 1.200 × 1.200 metros (1,2 km por lado) con campamento central y rutas hacia bosque, montañas, costa y profundidades.
- Colisión estática agrupada para los troncos del bosque, árboles del sendero, rocas laterales, las 38 cumbres, estribaciones de montaña y costa; tiendas, mirador y faro también bloquean físicamente con formas simplificadas.
- Tres expediciones jugables dentro del mismo mundo: el recorrido inicial cooperativo, «El puente de raíces» en el Bosque Antiguo y «El paso del viento» en las montañas.
- El catálogo contiene 15 espacios de nivel repartidos entre cinco regiones; tres están disponibles y doce siguen en preparación.
- Texturas de superficie independientes para terreno general, sendero, bosque, montaña, costa, cueva y piedra; se incluyen en el paquete y se cachean localmente.
- Movimiento ambiental de viento en vegetación, olas y espuma en costa, y parpadeo compartido de hoguera y faro.
- Perfil local y progresión de nivel: nueva partida/continuar, checkpoints, reaparición, recuerdos persistentes, cronómetro, récord y rango final.
- Inventario de sesión extensible con definiciones de objetos, acumulación, consumo y reconstrucción desde el progreso guardado.
- Gestor de objetivos con estados, progreso, restauración de sesión y orden distinto para práctica y cooperativo.
- Cámara de tercera persona con despeje volumétrico para evitar penetrar paredes y troncos, manteniendo el control táctil independiente.
- Métricas de FPS, percentiles de tiempo de fotograma, objetos, draw calls y memoria.
- Preset de exportación iOS arm64, icono de aplicación y workflow macOS para producir una IPA firmada de TestFlight cuando se configuren los secretos de Apple. Todavía no hay una IPA firmada ni una build publicada en TestFlight.
- Avatar provisional y entorno todavía procedural/low-poly: el mundo ya tiene regiones conectadas, pero los modelos PBR, fauna, edificios definitivos y misiones específicas de cada bioma siguen pendientes.

**Importante:** el transporte online y el servidor ya están preparados en el código, pero no existe todavía una dirección pública desplegada. La partida remota no puede utilizarse hasta configurar el VPS/dominio, el código privado y TLS descritos en `server/README.md`. El flujo de CI prueba el protocolo en localhost; no sustituye la prueba con dos móviles en redes externas.



## Estado técnico — 0.8.9 (build 28)

La versión 0.8.9 separa las capas de colisión del mundo y de los jugadores: los avatares ya no se bloquean entre sí en cooperativo, pero el suelo, los obstáculos y los sensores siguen usando máscaras específicas. Añade regresiones para comprobar que checkpoints, objetos, daño y meta detectan correctamente a ambos jugadores. También retira el prototipo monolítico y sus notas antiguas porque la escena activa ya utiliza la arquitectura modular. Conserva el mismo identificador y certificado Android para actualizar sobre 0.8.8. La CI no sustituye la validación física en móviles.
## Mundo abierto — 0.7.0

El mundo se construye como una única escena continua de 1.200 × 1.200 metros (1,2 km por lado). El campamento central conecta cuatro regiones alejadas entre sí mediante rutas visibles: el bosque al noroeste, las montañas al noreste, la costa al sureste y las profundidades al suroeste. El terreno se recorre sin cargar una escena nueva al cruzar de una región a otra.

La escala ampliada incluye 480 árboles regionales con copas compuestas, 720 arbustos de sotobosque y troncos caídos agrupados con MultiMesh, además del roble antiguo como hito; una cordillera de 38 cumbres instanciadas con estribaciones rocosas, una rampa física de ascenso y mirador; una costa con océano animado, línea rocosa, espuma y faro; y una cueva más profunda con galería lateral, estalagmitas y estalactitas transitables. El suelo principal conserva un único cuerpo estático de colisión; los detalles decorativos se agrupan y no crean colisiones individuales.

El circuito cooperativo original sigue integrado junto al campamento, con sus pulsadores, puerta, obstáculo, coleccionables, checkpoints y meta. Esta ampliación aumenta la escala y los puntos de orientación, pero no declara terminados los contenidos de campaña: siguen pendientes misiones propias por bioma, fauna, edificios definitivos, vegetación interactiva, interiores adicionales y pruebas de exploración prolongada en teléfonos físicos.

## iPhone / iOS

La exportación nativa de iOS se prepara en `export_presets.cfg`. La firma y distribución requieren Apple Developer Program, Team ID, certificado Apple Distribution y perfil App Store. Consulta [`ios/README.md`](ios/README.md) para configurar los secretos y generar una IPA para TestFlight. El cooperativo Android-iPhone utilizará el mismo servidor `wss://` y código de sala; el servidor público todavía debe desplegarse para probar partidas entre redes.

## Abrir el proyecto

1. Instala Godot 4.7.2 Standard.
2. Descarga o clona esta rama y abre `project.godot`.
3. Ejecuta `scenes/main.tscn`.

## Estructura

- `scenes/main.tscn`: escena de entrada.
- `scenes/player/player_avatar.tscn`: avatar temporal.
- `scripts/game/game_manager.gd`: ciclo de partida, cámara, spawner, objetivos y servidor dedicado.
- `scripts/core/network_session.gd`: LAN ENet, cliente WebSocket seguro, validación de código y servidor dedicado.
- `scripts/core/physics_layers.gd`: capas WORLD/PLAYER compartidas por cuerpos, sensores y raycasts.
- `scripts/player/player_avatar.gd`: movimiento, salto, autoridad local y animaciones temporales.
- `scripts/world/world_builder.gd`: escenario y lógica de puerta/pulsadores/coleccionables.
- `scripts/ui`: menú, HUD táctil y joystick virtual.
- `server/`: guía para VPS, proxy TLS Caddy y unidad systemd de ejemplo.
- `tests/`: pruebas de escena, mundo, telemetría y dos clientes online.
- `docs/`: diseño de juego, arquitectura, auditoría técnica, pipeline de recursos PBR/GLB y plan de pruebas.

## Controles — 0.5.0

- Joystick táctil con zona muerta más precisa y curva de respuesta para dosificar la marcha y alinear al personaje con precisión.
- El movimiento se calcula en relación con la orientación de la cámara; el personaje no deriva en círculos cuando se mantiene una dirección lateral.
- Botón CORRER independiente, con soporte equivalente para Shift y pulsación del stick izquierdo de un mando.
- Deslizar en la zona derecha de la pantalla gira la cámara; el stick derecho del mando controla la misma cámara.
- El stick izquierdo, la cruceta, WASD y las teclas de cursor comparten la misma ruta de movimiento; salto y sprint usan acciones comunes.
- El dedo del joystick conserva su control al pulsar salto o correr con otro dedo. Soltar el stick frena con más firmeza y no deja la entrada bloqueada.
- La pulsación de salto queda almacenada brevemente hasta que el personaje está apoyado, para no perderla durante el aterrizaje.
- Las zancadas siguen el desplazamiento físico real, con pies anclados al suelo mediante IK de dos articulaciones.
- El peso corporal se desplaza al acelerar, frenar y girar; pelvis, torso y brazos reaccionan de forma coordinada.
- El personaje comprime la pelvis al saltar y amortigua el aterrizaje sin perder el contacto del pie con el suelo.
- Pausar, salir o perder el foco limpia cualquier entrada retenida.

La CI incluye una prueba de integración que inyecta toques en el HUD, confirma que el personaje se desplaza en el mundo y verifica que el botón produce velocidad vertical positiva. La prueba automatizada no reemplaza la comprobación táctil final en un dispositivo Android físico.

## Progreso local

En práctica individual puedes iniciar una partida nueva o continuar una partida pendiente. El perfil guarda el último checkpoint, los recuerdos recogidos y el tiempo acumulado; al alcanzar la meta registra el tiempo, el récord y el rango. El progreso se almacena en `user://juntos_profile.cfg` en cada dispositivo. El guardado local no constituye todavía sincronización de partidas entre dispositivos.

## Menú y navegación

La portada presenta solo tres accesos: **Jugar**, **Multijugador** y **Ajustes**. Continuar o iniciar una partida nueva aparecen al entrar en Jugar. Las opciones de Wi-Fi e Internet y sus campos de conexión se muestran únicamente dentro de Multijugador. El menú adapta su disposición a pantallas horizontales y verticales.

## Cómo jugar

- **Práctica:** recorre el nivel sin compañero.
- **Wi-Fi local:** un jugador crea la partida y comparte la IP local y el puerto 7777; el segundo se une desde la misma red.
- **Online:** los dos jugadores introducen la misma dirección `wss://` y el mismo código privado configurado en el servidor. No depende de la Wi-Fi doméstica ni de abrir puertos en los routers de los jugadores.

El primer servidor online es una sala privada única por instancia, no un sistema de matchmaking. No permite todavía crear múltiples salas dinámicas.

## Compilación y pruebas

El workflow de GitHub Actions importa el proyecto con Godot 4.7.2, ejecuta las pruebas de escena, levanta un servidor WebSocket local, conecta dos clientes de prueba, comprueba los dos avatares replicados y exporta un APK Android arm64 de depuración.

El APK sigue siendo de desarrollo, no una publicación para Google Play. La CI no sustituye las pruebas físicas de Android, temperatura y rendimiento prolongado.

## Rendimiento

El renderizador Mobile, los materiales compartidos y MultiMesh para vegetación se conservan. El perfil de dispositivo fija un objetivo de 90 FPS para Xiaomi 12X y hasta 120 FPS para paneles compatibles como Galaxy S26 Ultra. La animación visible del rig se evalúa a frecuencia de presentación, mientras el Skeleton3D espejo se sincroniza a un máximo de 60 Hz. Las referencias de coleccionables y cristales se cachean al construir el mundo para evitar asignaciones y búsquedas por NodePath en el bucle de render. La resolución 3D puede adaptarse gradualmente entre 1.00 y 0.86 si se detectan caídas sostenidas; geometría, sombras, assets, densidad y HUD se conservan. El HUD de diagnóstico separa FPS reales/objetivo, frecuencia actual/solicitada, tiempo de fotograma, proceso y física. Estos FPS son objetivos, no resultados garantizados: hacen falta sesiones físicas en Xiaomi 12X y Galaxy S26 Ultra para validar temperatura, estabilidad y percentiles reales.

## Firma Android

La firma de las vistas previas Android está fijada a una clave estable, almacenada mediante el secreto `DEBUG_KEYSTORE_BASE64` y verificada por SHA-256 antes y después de exportar. La contraseña se recupera de un sobre cifrado ligado al keystore si el secreto opcional `PASSWORD` no está configurado. La CI no genera certificados alternativos. La versión 0.8.6 utiliza un identificador de paquete nuevo para instalarse sin borrar la aplicación antigua 0.8.1/0.8.2 ni sus datos locales. Las versiones siguientes deben conservar ese identificador y el certificado para actualizar normalmente. El progreso antiguo no se copia automáticamente. Consulta [docs/ANDROID_SIGNING.md](docs/ANDROID_SIGNING.md).

## Seguridad

No subas contraseñas, códigos de sala, keystores, tokens ni archivos `.env` al repositorio. El código privado de producción solo debe estar en el entorno del servidor.
