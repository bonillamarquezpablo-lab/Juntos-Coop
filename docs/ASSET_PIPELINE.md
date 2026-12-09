# Pipeline de arte y recursos de producción

## Situación actual

La rama contiene una maqueta construida mediante primitivas geométricas, materiales básicos y vegetación procedural instanciada. Es útil para validar controles y lógica, pero no alcanza una estética naturalista/fotorrealista. No hay un personaje GLB final, clips de animación profesionales ni un conjunto completo de materiales PBR.

No se debe afirmar que el juego es fotorrealista hasta integrar y revisar esos recursos dentro de Godot en los dispositivos objetivo.

## Personajes

Formato de intercambio: GLB/glTF 2.0.

Requisitos de cada personaje:
- Malla humanoide con topología deformable, UVs limpios y pesos de skinning revisados.
- Un Skeleton3D de referencia común, escala consistente y pose de reposo documentada.
- Clips separados: Idle, Walk, Run, Start, Stop, TurnLeft, TurnRight, JumpStart, JumpLoop, Fall, Land, Interact y Celebrate.
- Animaciones in-place para que el CharacterBody3D siga siendo autoridad del desplazamiento. Root motion solo se habilitará para acciones diseñadas expresamente.
- Materiales PBR con base color, normal, roughness y AO; metallic solo donde corresponda.
- LOD de malla y texturas con mipmaps. El avatar remoto puede usar un nivel de detalle inferior.

## Entorno

Cada kit modular debe incluir:
- Malla visual y colisión simplificada separadas.
- UVs y escala física consistente.
- Texturas PBR: base color, normal, roughness y ambient occlusion; metallic/height solo cuando aporten información real.
- LODs para árboles, rocas, vegetación y props.
- Variantes de material para evitar repetición evidente sin multiplicar draw calls innecesariamente.
- Instancing para vegetación repetida y colisión solo en elementos que el jugador pueda tocar.

## Iluminación y materiales

- Mantener materiales basados en física; evitar colores planos como sustituto de texturas de superficie.
- Diseñar cielo, exposición, niebla y dirección de luz como un conjunto coherente.
- Reservar sombras dinámicas para elementos importantes y medir el coste de cada luz.
- Validar transparencia/alpha scissor de follaje en el renderizador Mobile.
- Evitar depender de efectos costosos de escritorio que no estén disponibles o sean demasiado caros en Android.

## Presupuesto y validación

- Objetivo de 60 FPS: 16,67 ms por fotograma.
- P95 y picos deben medirse además de FPS medio.
- Revisar CPU, GPU, draw calls, triángulos, memoria, temperatura y consumo.
- Realizar una sesión mínima de 15 minutos con el nivel completo y dos jugadores.
- Probar el mismo contenido en un Android de gama media/baja.
- No retirar detalle visual para ocultar un cuello de botella; reducir coste mediante LOD, instancing, materiales compartidos, colisiones simplificadas y visibilidad por zonas.

## Pasos de integración

1. Aprobar el modelo humanoide y su esqueleto de referencia.
2. Importar GLB y validar orientación, escala, nombres de huesos y materiales.
3. Añadir adaptador de animación/retargeting a PlayerAvatar.
4. Sustituir gradualmente el rig procedural, manteniéndolo como fallback de desarrollo.
5. Crear un kit de entorno y materiales PBR coherentes.
6. Validar visualmente y perfilar en el teléfono antes de aprobar el recurso.

## Aprobación

Un recurso se considera integrado cuando:
- Se ve bien en la escena real, no solo en el visor del modelador.
- Se comporta correctamente bajo luz, sombra y movimiento.
- No produce errores de skinning, colisión ni sincronización en multijugador.
- Respeta los presupuestos medidos en los dispositivos objetivo.
