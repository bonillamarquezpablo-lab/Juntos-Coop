# Auditoría de animación Android — 0.8.18

## Cambios de rig
- El esqueleto runtime pasa de 42 a 53 huesos.
- Se añade SpineMid entre Spine y SpineUpper y se articula el bloque torácico.
- Los cuatro dedos largos de cada mano pasan de dos a tres falanges visibles/articuladas; el pulgar conserva dos.
- Cada pie incorpora un pivote distal adicional para el despegue.
- El informe runtime cuenta huesos, falanges y articulaciones enlazadas.

## Nuevas capas de movimiento
- Columna segmentada con respuesta escalonada desde pelvis a pecho.
- Apertura y flexión de dedos diferenciadas por dedo y estado.
- Pivote de caderas/tobillos al girar con poca velocidad.
- Flexión distal del pie en el despegue y contacto.

## Conservación
- No se cambian velocidades, cápsula, colisiones, físicas de mundo, controles, protocolo de red ni recursos de escenario.
- No se eliminan meshes, instancias, contenido o densidad.
- iOS sigue congelado en 0.8.15/build 34; solo se actualiza el preset Android.

## Límites
- El personaje continúa siendo una geometría procedural, no un humano GLB con skinning profesional.
- El Skeleton3D refleja las poses y prepara la futura malla skinned; no puede deformar una malla que todavía no existe.
- CI verifica jerarquía, nombres, enlaces y cambios de pose; no certifica calidad artística ni FPS en un teléfono.
- Medir CPU, frame time, temperatura y estabilidad con uno y dos jugadores en Android físico.
