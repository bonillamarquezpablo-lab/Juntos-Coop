# Personajes GLB

Coloca aquí los archivos `.glb` creados en Blender.

Ejemplo:
`assets/characters/mi_personaje.glb`

Después abre `scenes/lab/character_lab.tscn`, selecciona el nodo `Player` y establece `Character GLB Path` en el Inspector:
`res://assets/characters/mi_personaje.glb`

El GLB se importa como recurso del proyecto y se empaqueta con la aplicación. La carga desde `user://` también está preparada en el controlador para pruebas futuras, pero el selector de archivos Android todavía no está implementado.

No subas personajes que contengan datos personales, licencias de terceros no compatibles o material que no tengas derecho a distribuir.
