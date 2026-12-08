# Hoja de ruta

## Fase 0 — Base reproducible

- Importar el proyecto original y verificar que abre y se ejecuta.
- Conservar una etiqueta de referencia de la demo recibida.
- Configurar GitHub Actions para compilar un APK de prueba, sin publicar automáticamente una versión final.

**Salida:** compilación reproducible y referencia recuperable.

## Fase 1 — Cooperativo estable en dos móviles

- Ordenar creación y eliminación de jugadores.
- Definir autoridad de la partida y sincronización de estado.
- Sincronizar posiciones, animaciones, interruptores, objetos, puertas, puntos de control y victoria.
- Resolver desconexión y reconexión sin estados contradictorios.
- Probar físicamente dos Android conectados a la misma Wi-Fi.

**Salida:** una partida corta completa en dos teléfonos.

## Fase 2 — Identidad de los jugadores

- Pantalla de perfil y selección de avatar.
- Personalización modular de color, cara, pelo, ropa y accesorios.
- Guardado local de los dos perfiles en dispositivos distintos.
- Replicación del aspecto del avatar en la sesión.

**Salida:** cada persona entra en la partida con su propio personaje.

## Fase 3 — Primer nivel cooperativo

- Una zona de inicio, tutorial y controles táctiles configurables.
- Un puzle que requiere a los dos jugadores.
- Obstáculos con reinicio y puntos de control.
- Objetivo compartido, victoria y repetición.

**Salida:** primera experiencia que ya se puede jugar y disfrutar en pareja.

## Fase 4 — Minijuegos

- Dos o tres pruebas cortas inspiradas en party games de obstáculos, con reglas y escenarios originales.
- Marcador, tiempo, reinicio rápido y rotación de pruebas.

**Salida:** modo de minijuegos repetible.

## Fase 5 — Sesiones por Internet

- Crear/unirse mediante código privado.
- Servicio de salas y transporte adecuado para móviles detrás de routers/NAT.
- Gestionar pérdida de conexión, latencia, reentrada y cierre de sala.
- Mantener la opción LAN para pruebas locales cuando sea útil.

**Salida:** jugar desde dos redes diferentes, probado con dos dispositivos reales.

## Fase 6 — Contenido y publicación

- Más niveles, habilidades complementarias y progresión.
- Flujo validado para importar personajes GLB propios.
- Opciones, accesibilidad, audio y pruebas de rendimiento prolongadas.
- Compilaciones Android firmadas de forma segura y exportación para PC si procede.
