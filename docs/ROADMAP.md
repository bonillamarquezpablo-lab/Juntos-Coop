# Hoja de ruta actual de Juntos

## Base Android actual — 0.8.17

La base jugable conserva práctica individual, LAN, servidor WebSocket de una sala, perfil local, checkpoints, inventario inicial, objetivos, recorrido cooperativo y mundo continuo de 1.200 × 1.200 m. Android es la plataforma activa; iOS queda aparcado temporalmente. El avatar continúa siendo procedural, ahora con un Skeleton3D ampliado y nuevas capas de animación.

## 0.8.17 Android — Contacto de pies, audio 3D y sincronización de impacto (build 36)

- Contactos de pie con posición y normal de superficie persistidas durante el apoyo; ajuste de tobillos para rampas y terreno inclinado.
- Eventos de pisada en el instante de transición swing-to-stance y sonido 3D posicional con muestras procedurales reutilizables para ambos jugadores.
- Reacción al daño como capa aditiva replicada, separada del estado locomotor para conservar Jump/Fall/Walk/Run y el estado de suelo.
- Regresiones de contacto normalizado, eventos, esqueleto remoto y sincronización de impactos.
- Siguientes pasos: gait direccional, giro sobre pie de apoyo, IK de manos para interacción y medición de coste CPU/temperatura en Android físico.

## 0.8.16 Android — Rig humanoide ampliado y animación procedural avanzada (build 35)

- Skeleton3D de 42 huesos con columna segmentada, cuello, clavículas, extremidades, muñecas, falanges, tobillos y dedos de los pies.
- El rig procedural original se conserva y sincroniza sus poses al esqueleto; queda preparado para un futuro modelo con skinning.
- Nuevas capas de arranque, frenada, flexión de manos, toe-off, rotación de cuello/columna y reacción al daño.
- El estado Hit se replica para el jugador remoto.
- Próximo trabajo: locomoción lateral y hacia atrás, giros sobre el pie de apoyo, transiciones más ricas, IK de manos, escalada/interacción y pruebas de temperatura/FPS en Android físico.
- No bajar densidad, funciones ni calidad. Medir el coste del nuevo rig en el móvil antes de ampliar todavía más el número de huesos o efectos.

## 0.8.15 — Preparación escalonada del mundo (build 34)

- La construcción del mundo se divide en etapas que ceden fotogramas al motor entre regiones y grupos de instancias.
- Bosque, sotobosque, montaña, laderas, costa y hierba se preparan en lotes; se mantienen todos los elementos y densidades.
- Pantalla de carga con progreso por etapa; el menú solo aparece al completar mundo, iluminación, vegetación y colisiones.
- Smoke test y clientes multijugador esperan la señal de mundo listo.
- Validar tiempo total de carga, P95/P99 y temperatura en Android físico; no dar por hecho una mejora de FPS solo por superar CI.

## 0.8.14 — Caché persistente de recursos del mundo (build 33)

- Las texturas procedurales de suelo y caminos se generan en CI y se incluyen dentro del APK/paquete de la aplicación.
- En el primer uso se copian al almacenamiento privado y se reutilizan entre sesiones.
- La caché valida los PNG, regenera los dañados o ausentes y reconstruye mipmaps al cargar.
- El contenido visual y la resolución de textura permanecen intactos.
- La regresión automatizada comprueba escritura, lectura y reutilización desde disco.
- Siguiente paso: medir arranque y frame time en Android real antes de ampliar el sistema a más recursos.

## 0.8.9 — Higiene del proyecto y física cooperativa

- Una sola escena de entrada: `scenes/main.tscn`.
- Retirados el prototipo monolítico y las notas del ZIP que ya no representan el proyecto.
- Separadas las capas WORLD y PLAYER para que los avatares no se bloqueen entre sí.
- Mantener la detección de checkpoints, daño, objetos, puerta y meta con máscaras explícitas.
- Cubrir esas reglas con regresiones y mantener la firma/identidad de actualización Android.

## Trabajo aplazado — Personajes y arte humanoide

- Integrar un GLB humanoide con Skeleton3D y skinning revisado.
- Añadir clips separados para Idle, Walk, Jog, Run, Start, Stop, Turn, JumpStart, JumpLoop, Fall, Land, Interact y Celebrate.
- Usar mezclas por velocidad, dirección y estado físico; mantener CharacterBody3D como autoridad del desplazamiento.
- Retargeting, IK de pies y ajuste a pendientes sin introducir cuerpos físicos por articulación.
- Comparar el personaje en reposo, aceleración, frenada, giro, salto y multijugador.

## 0.8.10 — Colisión agrupada del bosque (build 29)

- Los 480 troncos y el roble antiguo tienen una superficie de colisión agrupada en un único cuerpo estático.
- Se conserva el instancing visual y no se crean nodos físicos por árbol.
- El sotobosque y las copas continúan siendo elementos visuales sin colisión para evitar que la vegetación bloquee el movimiento.

## 0.8.11 — Colisiones naturales agrupadas (build 30)

- Los 28 árboles del borde del recorrido y 18 rocas laterales quedan en un solo collider estático.
- Las 160 rocas de montaña y las 64 rocas de costa también usan una colisión agrupada por región.
- La geometría física es aproximada y no altera los meshes visibles ni las instancias MultiMesh.
- Hierba, arbustos, copas y troncos caídos no bloquean el paso; se mantienen como detalle visual deliberado.

## 0.8.12 — Cumbres, estructuras y ciclo ambiental (build 31)

- Las 38 cumbres tienen colisión estática agrupada. Sus posiciones físicas respetan un corredor libre para la rampa de ascenso.
- Las tiendas del campamento, el mirador y el faro tienen colisiones simplificadas coherentes con sus meshes.
- El ciclo día/noche actualiza cielo, ambiente y niebla cada 0,5 s, a 2 Hz.
- Se mantienen los meshes, las 38 cumbres, luces, materiales y vegetación existentes.

## 0.8.13 — Despeje volumétrico de cámara (build 32)

- La cámara utiliza un ShapeCast3D esférico en lugar de un rayo fino, con radio 0,18 m y máscara WORLD.
- Se limita a un resultado y se actualiza cada 75 ms para contener el coste adicional del barrido.
- La retirada ante una obstrucción es más rápida; la recuperación a la distancia normal sigue suavizada.
- El modelo de personaje y la sensibilidad de control no se modifican.

## Siguiente hito — Mundo y colisiones

- Ampliar gradualmente el terreno físico por sectores y añadir colisiones simplificadas a los elementos naturales que deban bloquear al jugador.
- Mantener meshes visuales y colisiones de juego separadas.
- Probar escalones, rampas, bordes, obstáculos móviles y contacto entre dos jugadores.
- Añadir LOD y streaming por región sin eliminar regiones, vegetación o detalle.

## Siguiente hito — Iluminación y materiales

- Incorporar materiales PBR coherentes para suelo, roca, madera, vegetación y agua.
- Refinar exposición, respuesta solar, ambiente y transiciones día/noche.
- Mantener una única fuente principal de sombras dinámicas hasta medir el coste de alternativas.
- Validar capturas comparables en Android físico; no declarar realismo por ajustes de color aislados.

## Calidad y publicación

- Ejecutar smoke tests, regresiones de juego, dos clientes online, exportación y verificación de firma.
- Medir frame time P50/P95/P99, CPU/GPU, memoria y temperatura en sesiones de al menos 15 minutos.
- Probar en móviles de gama alta, media y baja; distinguir resultados CI de mediciones reales.
- No retirar funciones o contenido para ocultar cuellos de botella. Priorizar instancing, LOD, visibilidad, batching y colisiones simplificadas.
- Desplegar el servidor online público y probar dos redes externas antes de considerar terminado el modo online.

La matriz de requisitos y presupuestos está en `docs/PRODUCTION_FOUNDATION.md`; el pipeline de recursos está en `docs/ASSET_PIPELINE.md`.
