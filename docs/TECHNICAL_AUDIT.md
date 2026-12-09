# Auditoría técnica — estado real

Fecha: 9 de diciembre de 2026.
Rama de referencia: feat/persistent-gameplay-foundation.
La CI headless no equivale a validación física en Android.

## Implementado y probado automáticamente en la rama base
- Práctica, controles táctiles, movimiento, salto, cámara y pausa.
- LAN ENet y cliente/servidor WebSocket para una sala de dos jugadores.
- Puerta de dos pulsadores, barra móvil, tres coleccionables y meta.
- Telemetría básica de FPS/frame time, objetos, draw calls y memoria.
- Exportación APK Android de depuración.

## Conectado en esta fase de desarrollo
- Checkpoints físicos conectados al GameManager.
- Réplica fiable de checkpoint desde autoridad y actualización del punto de reaparición.
- Persistencia local de checkpoints, coleccionables y tiempo transcurrido.
- Botón Continuar cuando existe una partida incompleta.
- Restauración de posición, coleccionables y checkpoint al reanudar.
- Registro de tiempo y coleccionables al completar el nivel.

## No implementado o no validado
- No hay recursos de arte realistas ni personaje humanoide final; el mundo y el avatar son primitivas geométricas.
- No hay campaña, inventario, economía/recompensas, audio de producción, creador de personajes ni catálogo de niveles.
- No hay lobby/matchmaking, reconexión de sesión ni servidor público desplegado.
- No hay benchmark térmico, GPU profiling completo ni sesiones prolongadas en teléfonos físicos.
- El juego no debe presentarse como fotorrealista ni listo para publicación.

## Criterios de aceptación siguientes
1. Probar guardado/continuar y checkpoints en Android tras cerrar/reabrir.
2. Probar sincronización de checkpoint y coleccionables en dos teléfonos físicos.
3. Integrar personaje GLB con esqueleto y clips reales.
4. Crear el primer entorno modular PBR con recursos licenciados.
5. Medir carga, CPU/GPU, memoria, temperatura y frame-time P95/P99.
6. Completar servicios de inventario, audio, flujo de niveles y opciones.

Ver docs/PRODUCTION_FOUNDATION.md para arquitectura objetivo y fases de producción.