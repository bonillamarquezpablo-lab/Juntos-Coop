# Android APK — flujo reproducible

## Objetivo

Generar un APK de depuración instalable para pruebas en dispositivos Android. No es una publicación de Google Play ni una compilación firmada para distribución comercial.

## Requisitos fijados

- Godot 4.7.2, sin .NET.
- Plantillas de exportación de la misma versión.
- OpenJDK 17.
- Android SDK Platform 35, Build Tools 35.0.1, Platform Tools, NDK 28.1.13356709 y CMake 3.10.2.4988404.
- Arquitectura Android arm64-v8a.

## Compilación automática

El workflow `.github/workflows/android-debug-apk.yml` importa el proyecto, ejecuta una prueba de arranque headless, exporta `build/Juntos-debug.apk` y lo publica como artefacto de GitHub Actions durante 14 días.

Se ejecuta en cada push a la rama de trabajo y en las pull requests dirigidas a `main`. También se puede iniciar manualmente desde Actions.

## Descarga del APK

1. Abrir la pestaña Actions del repositorio.
2. Entrar en la ejecución más reciente de **Android debug APK**.
3. Descargar el artefacto **Juntos-Android-debug**.
4. Extraer el ZIP e instalar `Juntos-debug.apk` en Android.

La compilación de depuración no utiliza una clave privada de publicación. No subir keystores ni contraseñas al repositorio.

## Qué demuestra la prueba

- Importación de recursos por Godot.
- Carga de la escena principal sin error fatal durante el arranque headless.
- Exportación del APK para arm64-v8a.

No demuestra todavía FPS, estabilidad térmica, calidad visual en móvil ni multijugador real entre dos teléfonos. Esas pruebas requieren instalar el APK y probarlo en dispositivos físicos.
