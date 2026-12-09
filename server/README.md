# Servidor online de Juntos

Esta carpeta documenta cómo ejecutar el servidor dedicado que usa el transporte WebSocket de Godot. La aplicación Android se conecta mediante `wss://`; el servidor valida un código privado compartido y admite como máximo dos jugadores autenticados.

## Estado y alcance

- La conexión LAN ENet (UDP 7777) se conserva para jugar en la misma Wi-Fi.
- El modo online usa `WebSocketMultiplayerPeer` y un servidor Godot dedicado.
- El servidor es autoritativo para los dos pulsadores, coleccionables y condición de victoria.
- Esta primera implementación es **una única sala privada por instancia**, protegida por un código configurado en el servidor.
- Todavía no hay creación dinámica de salas, matchmaking, cuentas, invitaciones gestionadas ni escalado a muchas partidas simultáneas. Para eso hará falta un servicio de lobby que asigne una instancia por sala.
- La conexión remota no se considera terminada hasta desplegar el servidor y probar dos Android en redes distintas.

El protocolo multijugador de alto nivel de Godot es un detalle de implementación del motor; no se debe sustituir este servidor por un servidor WebSocket genérico de Node/Python. El servidor debe ejecutar el proyecto con una versión compatible de Godot.

## Requisitos de despliegue

1. Un VPS o servidor Linux accesible desde Internet.
2. Un dominio o subdominio apuntando al servidor.
3. Godot 4.7.2 instalado en Linux, o una exportación Linux del proyecto que incluya el modo dedicado.
4. Caddy (o un proxy inverso equivalente) para terminar TLS y servir WebSocket seguro.
5. TCP 443 abierto en el firewall del proveedor. El puerto interno Godot 7778 debe permanecer privado en localhost.

No hay que abrir puertos en los routers de los jugadores.

## Configuración

Crea fuera del repositorio `/etc/juntos/server.env`:

```ini
JUNTOS_ROOM_CODE=pon-aqui-un-codigo-aleatorio-largo
JUNTOS_PORT=7778
JUNTOS_BIND_ADDRESS=127.0.0.1
```

Usa un código de 6 a 32 caracteres, privado y difícil de adivinar. No lo guardes en Git ni lo incluyas en el APK. Protege el archivo:

```bash
sudo chown root:root /etc/juntos/server.env
sudo chmod 600 /etc/juntos/server.env
```

Copia el proyecto de esta misma rama a `/opt/juntos` e inicia el servidor:

```bash
godot --headless --path /opt/juntos -- --juntos-server
```

El proceso lee `JUNTOS_ROOM_CODE`, `JUNTOS_PORT` y `JUNTOS_BIND_ADDRESS` del entorno. El ejemplo de unidad systemd de esta carpeta usa ese comando.

## TLS y proxy inverso

Adapta `Caddyfile.example` al dominio real. Caddy obtiene y renueva el certificado TLS automáticamente si el DNS y el acceso TCP 443 están bien configurados. Caddy reenvía WebSocket a Godot en localhost.

La dirección que se introduce en los dos móviles tendrá este formato:

```
wss://tu-dominio-real/game
```

Ambos jugadores introducen la misma dirección y el mismo código privado. El cliente valida TLS; no se desactiva la verificación del certificado.

## Prueba de aceptación obligatoria

- Dos Android se conectan desde redes diferentes (por ejemplo, Wi-Fi doméstica y red móvil del trabajo).
- Ambos introducen el endpoint WSS y el mismo código privado.
- Un código incorrecto es rechazado.
- Un tercer cliente es rechazado cuando la sala está llena.
- Ambos ven dos avatares, controlan solo el suyo y reciben las posiciones del otro.
- Los dos pulsadores, puerta, coleccionables y victoria coinciden en ambos dispositivos.
- Al salir un jugador, el avatar remoto desaparece y el otro puede volver al menú.
- El servidor se recupera tras reiniciarse.

Hasta completar estas pruebas, la función online debe mostrarse como experimental.
