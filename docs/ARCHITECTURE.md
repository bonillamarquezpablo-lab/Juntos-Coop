# Arquitectura de la primera base Android

## Escena principal
`scenes/main.tscn` contiene el GameManager, el WorldBuilder y el MultiplayerSpawner. El prototipo monolítico recibido se conserva como `main.gd` en la historia original; la escena de arranque ya no lo ejecuta.

## Módulos
- `scripts/game/game_manager.gd`: ciclo de partida, cámara, spawner, objetivos y transición de menú/HUD.
- `scripts/core/network_session.gd`: ciclo de vida ENet, anfitrión, unión, direcciones locales y señales de desconexión.
- `scripts/player/player_avatar.gd`: avatar temporal, autoridad de movimiento, colisiones y clips de prototipo.
- `scripts/world/world_builder.gd`: construcción del nivel, materiales compartidos, obstáculos, puerta y coleccionables.
- `scripts/ui/main_menu.gd`: menú y opciones de práctica/LAN.
- `scripts/ui/game_hud.gd` y `virtual_joystick.gd`: interfaz táctil, pausa y métricas ligeras.

## Modelo de red inicial
El jugador controla únicamente el avatar cuya autoridad le pertenece. `MultiplayerSynchronizer` replica transform y estado de animación. El anfitrión gestiona la apertura de la puerta, coleccionables y victoria y replica esos eventos como RPC fiables.

Esto es una base para una prueba LAN, no un sistema antitrampas ni un backend de Internet. Hay que probarlo en dos teléfonos reales antes de considerar estable la sesión.

## Rendimiento
- Renderizador Mobile.
- 60 FPS como objetivo, no como rendimiento medido.
- Materiales StandardMaterial3D reutilizados dentro del generador de mundo.
- Escenario de geometría simple y conjunto acotado de cuerpos físicos.
- Métricas HUD actualizadas cada 250 ms para no medir/renderizar texto cada frame.
- No se declaran resultados de FPS sin mediciones en dispositivos físicos.
