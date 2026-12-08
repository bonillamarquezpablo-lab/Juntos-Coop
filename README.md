# Juntos

Videojuego cooperativo 3D para dos jugadores. La idea es combinar niveles de cooperación y puzles —con habilidades y objetivos complementarios— con pruebas cortas de obstáculos y minijuegos. El proyecto parte de un prototipo en Godot 4 para Android.

> Estado actual: prototipo técnico temprano. La rama de trabajo añade una primera separación de módulos y un flujo automático para producir APKs de depuración; todavía no es una versión final ni tiene el multijugador validado en dos teléfonos.

## Objetivo del proyecto

- Dos personas juegan desde sus propios dispositivos.
- Cada persona elige y personaliza su propio personaje.
- Los niveles premian la coordinación: activar mecanismos, ayudarse, sincronizar saltos y resolver puzles.
- Hay pruebas cortas de plataformas y obstáculos, además de una campaña cooperativa.
- Android es la primera plataforma objetivo; se estudiará exportar también a PC cuando la base sea estable.

## Abrir el proyecto

1. Instala Godot 4.7.2.
2. Descomprime o clona el repositorio.
3. En Godot, importa la carpeta que contiene `project.godot`.
4. Ejecuta el proyecto con F6/F5 o desde el editor.

La primera exportación prevista es Android. El preset está en `export_presets.cfg`. El flujo automatizado está documentado en [docs/ANDROID_BUILD.md](docs/ANDROID_BUILD.md).

## Estructura

- `main.gd`: coordinación de la sesión, entrada táctil, física y reglas del prototipo.
- `scripts/world/world_builder.gd`: construcción del escenario de prueba.
- `scripts/player/player_factory.gd`: creación del jugador temporal y clips provisionales.
- `scripts/ui/main_menu.gd`: menú adaptable y ayudas táctiles.
- `main.tscn`: escena principal.
- `project.godot`: configuración del proyecto.
- `export_presets.cfg`: preset Android inicial.
- `AGENTS.md`: reglas compartidas para agentes de programación.
- `docs/`: diseño, auditoría, arquitectura, hoja de ruta y pruebas.

## Compilación APK

GitHub Actions ejecuta importación, prueba de arranque headless y exportación de un APK de depuración arm64. El artefacto se descarga desde la ejecución del workflow **Android debug APK** en la pestaña Actions. La compilación de depuración no es una versión firmada para Google Play.

## Seguridad del repositorio

No se incluyen claves de firma ni `debug.keystore`. No subas keystores, contraseñas, tokens, archivos `.env` ni credenciales al repositorio. Este repositorio está configurado actualmente como público; por tanto, no subas credenciales, claves de firma ni datos personales.

## Estado de validación

El workflow comprueba importación, arranque headless y exportación APK. No mide FPS ni sustituye las pruebas en dos teléfonos Android. No se debe declarar que el multijugador funciona hasta probar dos dispositivos conectados y comprobar que ambos ven el mismo estado del juego.
