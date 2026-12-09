# Documento de diseño — Juntos

## Visión

Una aventura 3D cooperativa para exactamente dos personas, pensada primero para dos móviles Android. La diversión nace de ayudarse, coordinarse y resolver obstáculos que exigen comunicación.

## Bucle de juego de la primera partida

1. Iniciar una partida nueva o continuar una partida guardada.
2. Aprender movimiento y salto.
3. Superar obstáculos y activar puntos de control.
4. Encontrar tres recuerdos opcionales/coleccionables.
5. Resolver la puerta de dos pulsadores en cooperativo.
6. Llegar a la zona física de meta.
7. Recibir rango, tiempo final, mejor marca y progreso guardado.

En modo práctica individual la puerta de cooperación se mantiene abierta para que el usuario pueda probar todo el recorrido sin un segundo jugador.

## Sistemas de juego

- **Movimiento:** aceleración, frenada, salto, caída y reaparición en checkpoint.
- **Progreso:** perfil local, partida reanudable, coleccionables guardados y estado por nivel.
- **Objetivos:** pulsadores, puerta, recuerdos y zona de meta.
- **Rendimiento:** telemetría de frame time, FPS, draw calls, objetos y memoria.
- **Ajustes:** sensibilidad de movimiento y respuesta de cámara.
- **Cooperación:** dos jugadores, autoridad de sesión y sincronización de estado de objetivos.

## Principios de diseño

1. Los dos jugadores deben ser importantes: evitar que uno pueda resolver siempre todo por el otro.
2. Las mecánicas deben ser comprensibles con controles táctiles.
3. Fallar debe ser recuperable: checkpoints y reintentos rápidos.
4. Cada nivel debe combinar exploración, coordinación y un objetivo claro.
5. Rendimiento móvil, accesibilidad y legibilidad visual son requisitos de diseño, no tareas finales.

## Personajes

La malla de cápsulas y piezas del prototipo es temporal. La primera versión de producción necesita:
- Un cuerpo humanoide GLB con topología y skinning limpios.
- Un Skeleton3D de referencia común.
- Clips reales para reposo, caminar, correr, iniciar/parar, giros, salto, caída, aterrizaje, interacción y celebración.
- Materiales PBR y LOD adecuados a Android.

El creador de personajes se construirá después de estabilizar el rig común, la escala y las animaciones.

## Mundo y dirección visual

El objetivo visual es naturalista/fotorrealista, pero la maqueta actual no cumple ese objetivo. Para alcanzarlo hacen falta:
- Modelos de terreno, rocas, árboles, hierba y props de producción.
- Texturas PBR coherentes, variación de materiales y detalle a escala.
- Iluminación, cielo, niebla y sombras coherentes con el renderizador Mobile.
- LOD, instancing, colisiones simplificadas y presupuestos de GPU por nivel.

El realismo no se consigue aumentando la cantidad de primitivas de un escenario provisional.

## Plataformas

- Prioridad inicial: Android, dos teléfonos y controles táctiles.
- Posible ampliación a PC cuando el control, la cámara, la interfaz y la calidad de recursos estén preparados.
