# Registro de cambios

## 0.1.1 — Base Android y primera separación de módulos

- Se añade un workflow de GitHub Actions para importar, comprobar el arranque y exportar un APK Android arm64 de depuración.
- Se separa la construcción del escenario en `scripts/world/world_builder.gd`.
- Se separa la creación del jugador y sus animaciones provisionales en `scripts/player/player_factory.gd`.
- Se crea un menú táctil adaptable en `scripts/ui/main_menu.gd`, con creación y unión de partida por IP local.
- Se añaden clips provisionales Idle, Walk y Jump para la cápsula temporal.
- Se documentan el flujo de APK y la arquitectura incremental.
- Se conserva Godot 4.7.2, renderizador móvil y objetivo de 60 FPS.
- No se declara validado el multijugador ni el rendimiento en dispositivos físicos.

## 0.1.0 — Base recibida y documentada

- Se conserva el prototipo original de Godot recibido en `juntos.zip`.
- Se añade documentación de diseño, auditoría técnica, hoja de ruta y pruebas.
- Se definen reglas comunes para Claude y ChatGPT/Codex.
- Se excluyen del repositorio los archivos de firma y los keystores.

## Revisión inicial del prototipo

- Se documentan límites de sincronización detectados en el código original.
- Se conserva el objetivo de Android y Godot 4.7.2 señalado en las notas de origen, sin afirmar que el proyecto se haya ejecutado o compilado.
- Se aclara que el repositorio actual es público y que no deben subirse secretos, claves ni materiales de firma.
