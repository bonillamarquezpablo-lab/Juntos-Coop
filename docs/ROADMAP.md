# Hoja de ruta

## Fase 0 — Base reproducible (en curso)

- [x] Conservar y documentar el prototipo original.
- [x] Separar la construcción del mundo, la creación del jugador y el menú en módulos iniciales.
- [x] Añadir un workflow para importar, probar el arranque y exportar un APK Android de depuración.
- [ ] Obtener una ejecución correcta del workflow y descargar el primer APK.
- [ ] Instalarlo y verificar el arranque en un Android físico.

**Salida:** APK de prueba reproducible y referencia recuperable.

## Fase 1 — Cooperativo estable en dos móviles

- Ordenar creación y eliminación de jugadores.
- Definir autoridad de la partida y sincronización de estado.
- Sincronizar posiciones, animaciones, interruptores, objetos, puertas, puntos de control y victoria.
- Resolver desconexión y reconexión sin estados contradictorios.
- Probar físicamente dos Android conectados a la misma Wi-Fi.

**Salida:** una partida corta completa en dos teléfonos.

## Fase 2 — Mundo y jugabilidad

- Convertir la pista de prueba en escenas y recursos reutilizables.
- Añadir zona de inicio, tutorial y controles táctiles configurables.
- Añadir puntos de control, obstáculos variados y puzles cooperativos.
- Preparar sistema de niveles y transición entre escenas.
- Medir CPU, GPU, memoria, temperatura y tiempos de fotograma en Android.

**Salida:** primer nivel cooperativo estable y medible.

## Fase 3 — Animación y personajes

- Sustituir la cápsula temporal por una plantilla humanoide común.
- Añadir locomoción Idle, Walk, Run, Jump, caída y recuperación con transiciones.
- Sincronizar estados de animación en red.
- Incorporar después los personajes GLB propios, con esqueleto y nombres de animación normalizados.

**Salida:** personajes animados coherentes en ambos dispositivos.

## Fase 4 — Identidad y perfiles

- Pantalla de perfil y selección de avatar.
- Personalización modular de color, cara, pelo, ropa y accesorios.
- Guardado local de perfiles.
- Replicación del aspecto del avatar en la sesión.

**Salida:** cada persona entra en la partida con su propio personaje.

## Fase 5 — Minijuegos e Internet

- Dos o tres pruebas cortas originales, con marcador y reinicio rápido.
- Crear/unirse mediante código privado.
- Servicio de salas y transporte adecuado para móviles detrás de routers/NAT.
- Gestionar pérdida de conexión, latencia, reentrada y cierre de sala.
- Mantener la opción LAN para pruebas locales.

**Salida:** sesiones repetibles y partidas entre redes distintas, probadas con dos dispositivos reales.

## Fase 6 — Contenido y publicación

- Más niveles, habilidades complementarias y progresión.
- Opciones, accesibilidad y audio.
- Pruebas de rendimiento prolongadas y optimización por perfiles de dispositivo.
- Compilaciones Android firmadas de forma segura y exportación para PC si procede.
