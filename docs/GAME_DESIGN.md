# Documento de diseño — Juntos

## Visión

Una aventura 3D cooperativa para exactamente dos personas, pensada primero para dos móviles Android. La diversión principal nace de ayudarse y coordinarse. Se combinarán:

- **Aventura cooperativa:** niveles con mecanismos, rutas y puzles que exigen colaboración.
- **Pruebas de obstáculos:** recorridos cortos con saltos, plataformas móviles, trampas y puntos de control.
- **Minijuegos:** desafíos breves para jugar en pareja, con puntuación y repetición rápida.
- **Personajes propios:** cada jugador tiene un avatar persistente y reconocible.

## Principios de diseño

1. Los dos jugadores deben ser importantes: evitar que uno pueda resolver siempre todo por el otro.
2. Las mecánicas deben ser comprensibles con controles táctiles.
3. La cooperación debe ser divertida incluso cuando se falla: reintentos rápidos y puntos de control razonables.
4. Los niveles deben ofrecer variedad sin exigir un mundo enorme desde el principio.
5. Rendimiento móvil y legibilidad visual son requisitos de diseño, no tareas finales.

## Creador de personajes: alcance por etapas

### Primera versión

- Elegir uno de varios cuerpos/base de personaje.
- Cambiar colores principales y secundarios.
- Elegir pelo, cara, ropa y accesorios de una colección de piezas compatibles.
- Elegir nombre y guardar el aspecto en el dispositivo.

### Etapa posterior

- Ampliar piezas, atuendos y animaciones.
- Incorporar modelos propios en formato GLB, siempre que respeten una plantilla técnica común: escala, orientación, esqueleto, nombres de huesos, materiales y animaciones.
- Validar los modelos importados para evitar que un avatar rompa la escena o perjudique el rendimiento.

No se intentará permitir cualquier modelo 3D arbitrario desde el primer prototipo: primero se construirá un sistema modular estable.

## Primer prototipo jugable

- Dos jugadores se unen a una sesión.
- Ambos seleccionan un avatar y un color identificativo.
- Un nivel corto contiene al menos un mecanismo que requiere a los dos jugadores y una sección de obstáculos.
- Ambos ven las mismas posiciones, puertas, interruptores, objetos y resultado.
- Al completar el nivel, aparece una pantalla de victoria conjunta y opción de repetir.

## Primeras expediciones jugables

1. **El primer encuentro:** recorrido inicial para aprender el movimiento y la cooperación, con pulsadores, puerta, obstáculo, recuerdos y meta.
2. **El puente de raíces:** expedición por el Bosque Antiguo. El grupo parte del sendero, cruza el puente natural, recupera tres recuerdos y llega al manantial oculto. Incluye un checkpoint en el puente y una salida propia.
3. **El paso del viento:** ascensión por la rampa de montaña hasta el faro de señales. El grupo recupera tres recuerdos durante la subida, activa un checkpoint intermedio y termina en la plataforma de la cumbre.

El catálogo reserva quince expediciones en cinco regiones. Tres ya son jugables; las demás permanecen como espacios de diseño hasta que tengan geometría, objetivos, progresión, guardado y pruebas conectadas.

## Plataformas

- Prioridad inicial: Android, dos teléfonos y controles táctiles.
- Posible ampliación: Windows/Linux para PC cuando el control, la cámara y la interfaz puedan adaptarse correctamente.
