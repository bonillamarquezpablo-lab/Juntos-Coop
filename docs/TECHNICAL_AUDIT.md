# Auditoría de la base recibida

Fuente inspeccionada: archivo `juntos.zip` entregado para este proyecto.

## Contenido encontrado

- `project.godot`: proyecto Godot 4, renderizador móvil, límite configurado de 60 FPS y resolución base 1280×720.
- `main.tscn`: escena principal 3D que instancia `main.gd`.
- `main.gd`: creación del escenario, menú, dos jugadores, controles táctiles, obstáculos, corazones y lógica básica de conexión.
- `export_presets.cfg`: preset de exportación Android con arquitectura arm64-v8a e Internet habilitado.
- `LEEME.txt`: indica Godot 4.7.2, Android, Wi-Fi local, puerto 7777 y objetivo de 60 FPS en Xiaomi Mi 11 Pro.
- `debug.keystore`: venía dentro del ZIP original; se ha omitido de esta base para no versionar material de firma.

## Lo que ya hace el prototipo

- Crea una pequeña pista con suelo, puerta, barra móvil, botones y objetos coleccionables.
- Permite crear partida como anfitrión y unirse indicando una IP.
- Usa `ENetMultiplayerPeer` y RPC para transmitir la posición del jugador.
- Permite moverse y saltar mediante controles táctiles.
- La puerta se abre al pisar los dos botones y el nivel termina cuando ambos llegan a la meta.

## Límites y riesgos técnicos conocidos

- La conexión está planteada para Wi-Fi local y dirección IP; no hay salas por código, emparejamiento, relay ni servicio de servidor para jugar desde redes distintas.
- La sincronización actual no debe considerarse multijugador validado: `main.gd` envía posiciones mediante un RPC no fiable ordenado, pero no define una autoridad de partida completa ni sincroniza explícitamente un estado autoritativo para puertas, interruptores, objetos y final de nivel. La creación de los dos jugadores en ambos extremos también necesita verificarse con dos dispositivos reales.
- La señal `peer_disconnected` provoca un reinicio de la escena completa. No existe todavía una recuperación de sesión ni una reconexión conservando el estado.
- No hay creador de personajes ni persistencia de avatares.
- El juego está concentrado prácticamente en un único script (`main.gd`), por lo que habrá que separar responsabilidades gradualmente, sin reescribirlo todo de golpe.
- No hay campaña, selección de niveles, sistema de progreso, audio, opciones ni sistema de minijuegos.
- No se recibió ningún workflow de `.github/workflows/`; aunque las notas originales mencionan GitHub Actions y publicación de APKs en Releases, el ZIP no contiene una automatización que permita verificar esa afirmación.
- No se ha ejecutado el proyecto ni se ha compilado un APK durante esta auditoría. El objetivo de 60 FPS es una meta indicada en las notas, no un rendimiento medido.

## Limitación de esta auditoría

Esta revisión es estática y se basa en los archivos incluidos en `juntos.zip`. No equivale a una ejecución del proyecto, una prueba de red ni una compilación. No se debe presentar la demo como jugable en cooperativo real hasta completar la lista de pruebas.

## Próxima revisión técnica

1. Importar y ejecutar con la versión Godot 4.7.x declarada por el proyecto.
2. Probar anfitrión y cliente en dos teléfonos dentro de la misma Wi-Fi.
3. Verificar aparición, movimiento, salto, colisiones, interruptores, objetos, desconexión y reconexión.
4. Medir FPS y tiempos de frame en los dispositivos objetivo.
5. Solo después, preparar el transporte para partidas por Internet.
