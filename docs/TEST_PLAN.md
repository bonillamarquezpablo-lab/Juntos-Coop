# Plan de pruebas de Juntos

La CI headless cubre rutas automatizables. Las casillas de dispositivo físico y redes externas solo se marcarán después de ejecutarlas en hardware real.

## CI / Perfil y progreso
- [ ] Importación Godot 4.7.2 sin errores.
- [ ] Perfil carga, guarda y migra valores por defecto.
- [ ] Nueva partida crea progreso limpio y aumenta intentos.
- [ ] Continuar recupera checkpoint, recuerdos y tiempo.
- [ ] Un checkpoint nuevo se guarda y no se duplica.
- [ ] Caer devuelve al jugador al último checkpoint.
- [ ] Un recuerdo se guarda una sola vez.
- [ ] La finalización registra tiempo, mejor tiempo y rango.
- [ ] Partida completada no vuelve a ofrecerse como pendiente.
- [ ] Ajustes de sensibilidad/cámara se limitan al rango válido y persisten.

## Mundo y objetivos
- [ ] Dos zonas físicas de checkpoint detectan al jugador.
- [ ] Pulsadores cambian señal visual para los dos clientes.
- [ ] Puerta abre con dos jugadores distintos en los pulsadores.
- [ ] Barra móvil y colisión se mueven en sincronía física.
- [ ] Los tres recuerdos se recogen una sola vez.
- [ ] La zona física de meta detecta al jugador dentro de sus límites.
- [ ] Dos jugadores deben llegar para cerrar el objetivo cooperativo.
- [ ] En práctica individual se puede recorrer el nivel completo.

## Controles y locomoción
- [ ] El joystick convierte correctamente coordenadas de pantalla.
- [ ] Movimiento y salto simultáneos con dos dedos.
- [ ] Pausa/pérdida de foco limpian entradas.
- [ ] Marcha, carrera, giro, frenada, salto y aterrizaje no bloquean la física.
- [ ] El personaje vuelve a la postura de reposo.
- [ ] Verificar en pantalla táctil real, no solo inyectando eventos.

## Multijugador
- [ ] El servidor local rechaza un código inválido.
- [ ] Dos clientes se autentican y reciben avatares.
- [ ] Movimiento remoto replica posición y orientación.
- [ ] Puerta, recuerdos, checkpoints y victoria coinciden en ambos móviles.
- [ ] Probar desconexión y volver a crear una sesión.
- [ ] Probar dos teléfonos Android en la misma Wi-Fi.
- [ ] Probar dos redes diferentes contra un servidor público desplegado.

## Android y rendimiento
- [ ] Godot importa, exporta, firma y alinea el APK.
- [ ] Instalar/actualizar en Samsung Galaxy S26 Ultra.
- [ ] Medir FPS medio, P50, P95 y frame máximo en una sesión de 15 minutos.
- [ ] Medir CPU/GPU, memoria, temperatura y consumo.
- [ ] Repetir con dos jugadores y en un móvil de gama media/baja.
- [ ] Confirmar que no se baja la calidad visual para ocultar un cuello de botella.

## Arte de producción
- [ ] Integrar personaje GLB/Skeleton3D y validar skinning.
- [ ] Validar clips reales de locomoción e interacción.
- [ ] Integrar texturas PBR y modelos de entorno.
- [ ] Validar LOD, sombras, foliage y materiales en Android.
- [ ] Revisión visual en dispositivos reales.
