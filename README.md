# Juntos

Videojuego cooperativo 3D para dos jugadores. La idea es combinar niveles de cooperación y puzles —con habilidades y objetivos complementarios— con pruebas cortas de obstáculos y minijuegos. El proyecto parte de un prototipo en Godot 4 para Android.

> Estado actual: prototipo técnico temprano. Este repositorio todavía no representa un juego terminado ni una versión lista para publicar.

## Objetivo del proyecto

- Dos personas juegan desde sus propios dispositivos.
- Cada persona elige y personaliza su propio personaje.
- Los niveles premian la coordinación: activar mecanismos, ayudarse, sincronizar saltos y resolver puzles.
- Hay pruebas cortas de plataformas y obstáculos, además de una campaña cooperativa.
- Android es la primera plataforma objetivo; se estudiará exportar también a PC cuando la base sea estable.

La inspiración es el juego cooperativo de aventuras y los party games de obstáculos. Juntos tendrá escenarios, personajes, reglas y presentación originales; no se copiarán personajes, mapas, música, marcas ni recursos protegidos de otros juegos.

## Abrir el proyecto

1. Instala una versión Godot 4.7.x compatible con la versión indicada en `docs/TECHNICAL_AUDIT.md`.
2. Descomprime o clona el repositorio.
3. En Godot, importa la carpeta que contiene `project.godot`.
4. Ejecuta el proyecto con F6/F5 o desde el editor.

La primera exportación prevista es Android. El preset está en `export_presets.cfg`; habrá que configurar las plantillas de exportación y el SDK/JDK de Android en el equipo que genere el APK.

## Estructura

- `main.gd` y `main.tscn`: prototipo original recibido, preservado como punto de partida.
- `project.godot`: configuración del proyecto.
- `export_presets.cfg`: preset Android inicial.
- `AGENTS.md`: reglas compartidas para agentes de programación.
- `CLAUDE.md`: instrucciones de entrada para Claude Code.
- `docs/`: diseño, auditoría, hoja de ruta, pruebas y flujo de trabajo de IA.

## Seguridad del repositorio

No se incluyen claves de firma ni `debug.keystore`. No subas keystores, contraseñas, tokens, archivos `.env` ni credenciales al repositorio. Se recomienda mantener el repositorio privado durante el desarrollo inicial. Este repositorio está configurado actualmente como público; por tanto, no subas credenciales, claves de firma, datos personales ni archivos `.env`.

## Estado de compilación

No se afirma que exista actualmente una compilación APK validada ni un flujo de GitHub Actions. La automatización de compilación se añadirá y probará como una tarea separada.
