# Arquitectura de Juntos

El mapa de sistemas y los contratos de producción están descritos en docs/PRODUCTION_FOUNDATION.md. Esta arquitectura se migra gradualmente: no se reescribe el prototipo monolítico ni se retiran funciones sin pruebas.

## Escena y autoridad actual

- GameManager coordina el ciclo de partida, el spawner, los objetivos, el HUD y el servidor dedicado.
- NetworkSession mantiene LAN ENet, cliente WebSocket seguro, autenticación de sala y ciclo de conexión.
- PlayerAvatar gestiona movimiento y autoridad local; expone el punto de reaparición.
- HumanoidLocomotion controla el rig geométrico temporal; no es animación de producción.
- WorldBuilder genera el recorrido de prueba, mecanismos, coleccionables y zonas de checkpoint.
- GameProfile persiste ajustes y progreso local versionado.
- MainMenu y GameHUD presentan entrada, pausa y telemetría.

## Sistemas conectados en esta fase

- Los volúmenes de checkpoint notifican al gestor; la autoridad replica el checkpoint y los avatares actualizan su punto de reaparición.
- El perfil guarda checkpoint, coleccionables y tiempo transcurrido.
- La práctica individual permite continuar una partida incompleta desde el último checkpoint, restaurando los recuerdos encontrados.
- Completar el recorrido registra tiempo, mejor marca y coleccionables.

## Límites

El mundo sigue siendo una demo construida con primitivas geométricas. No hay todavía campaña, inventario, audio de producción, creador de personajes, catálogo de niveles, matchmaking ni servidor público. La arquitectura objetivo y los criterios visuales y de rendimiento están en docs/PRODUCTION_FOUNDATION.md.