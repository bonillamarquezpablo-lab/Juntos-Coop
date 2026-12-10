## 0.8.16 Android — Rig y animación

- El avatar conserva el rig de Node3D que ya controla el movimiento y añade un Skeleton3D paralelo con 42 huesos nominales y jerarquía parentada.
- La pose local de cada articulación procedural se transforma respecto a su pose de reposo y se sincroniza al Skeleton3D; el esqueleto queda preparado para una futura malla skinned, pero el avatar visible actual sigue siendo el procedural existente.
- Manos con muñeca, palma, pulgar y cuatro dedos con dos falanges por dedo; pies con articulación de dedos; columna segmentada, cuello y clavículas.
- Los canales secundarios añaden anticipación, frenada, flexión digital, toe-off y reacción de impacto.
- El estado animation_state replicado incluye Hit; el remoto dispara la reacción al detectar el cambio de estado.
- Riesgo de rendimiento: la sincronización de 42 huesos se realiza por tick de física. Se debe medir CPU/frame y temperatura en Android real. CI valida jerarquía y regresiones, no rendimiento de GPU/CPU en el dispositivo.

