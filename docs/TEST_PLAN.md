# Plan de pruebas

## Importación y ejecución

- [ ] El proyecto abre sin errores en Godot 4.7.x.
- [ ] La escena principal inicia sin errores de script.
- [ ] Los controles táctiles aparecen y responden correctamente.

## Dos dispositivos en la misma Wi-Fi

- [ ] El anfitrión crea una sesión.
- [ ] El segundo teléfono se une con la IP correcta.
- [ ] Ambos ven a los dos personajes.
- [ ] Movimiento y salto se reflejan en ambos dispositivos.
- [ ] Los personajes colisionan correctamente con el escenario.
- [ ] Los dos interruptores abren la puerta en ambos dispositivos.
- [ ] Los objetos recogidos muestran el mismo estado.
- [ ] Caer o reiniciar no deja a los jugadores en estados distintos.
- [ ] Al desconectar un teléfono, la sesión informa del problema y permite volver a empezar.
- [ ] Los dos jugadores completan el nivel y ambos ven la victoria.

## Rendimiento móvil

- [ ] Registrar FPS medios y percentiles de tiempo de frame.
- [ ] Comprobar memoria, temperatura y consumo en una sesión de al menos 15 minutos.
- [ ] Probar una escena con ambos personajes, físicas y mecanismos activos.
- [ ] Registrar modelo del teléfono, versión Android y renderer/GPU.

## Internet

No marcar como superado hasta probar una partida real entre dos redes diferentes, no solo dos teléfonos en la misma Wi-Fi.
