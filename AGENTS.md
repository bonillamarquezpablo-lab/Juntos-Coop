# Reglas obligatorias para agentes de IA

Lee `README.md` y los documentos relevantes de `docs/` antes de modificar el proyecto.

## Prioridades

1. Mantener el juego funcional y preservar las características existentes.
2. Implementar cambios pequeños, completos y verificables.
3. Priorizar estabilidad, sincronización multijugador y rendimiento móvil.
4. No sustituir el motor, cambiar la arquitectura principal ni eliminar contenido sin una razón técnica demostrada y una propuesta explícita.

## No hacer

- No borrar funciones, niveles, recursos o pruebas para conseguir que una compilación pase.
- No reducir densidad visual, calidad gráfica o alcance de juego como solución automática a un problema de rendimiento.
- No reescribir todo `main.gd` de golpe. Dividirlo gradualmente, conservando el comportamiento y probando cada paso.
- No mezclar cambios no relacionados en una misma tarea.
- No modificar `main` directamente para una función nueva: crear una rama y proponer un Pull Request.
- No hacer `push --force`, borrar ramas o eliminar datos del usuario.
- No añadir recursos con licencias dudosas ni copiar contenido de otros videojuegos.
- No incluir claves, tokens, contraseñas o keystores en Git.

## Forma de trabajar

- Antes de editar, inspecciona el estado actual y explica brevemente qué archivos se tocarán.
- Trabaja en una sola tarea acotada por rama.
- Conserva compatibilidad con Godot 4.7.x salvo que se apruebe expresamente una actualización.
- Entrega archivos completos cuando el usuario necesite reemplazarlos manualmente; preferiblemente realiza cambios versionados en GitHub.
- Añade o actualiza pruebas cuando se cambie lógica de juego o red.
- Ejecuta las pruebas disponibles y distingue con claridad entre pruebas automáticas, pruebas en editor y pruebas reales en dos móviles.
- No declares que el multijugador funciona hasta probar dos dispositivos conectados y comprobar que ambos ven el mismo estado del juego.
- Registra los cambios y las limitaciones en `CHANGELOG.md` o en la descripción del Pull Request.
- Si no puedes ejecutar Godot o probar en Android, dilo claramente y no inventes resultados.

## Criterios de rendimiento

Objetivo de diseño: experiencia fluida a 60 FPS en móviles compatibles, con pruebas específicas en dispositivos de gama media y baja. Mide CPU, GPU, memoria, tiempos de carga y estabilidad térmica. No des por resuelto el rendimiento solo porque el proyecto compile.
