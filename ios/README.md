# JUNTOS para iPhone (iOS)

## Distribución prevista

La forma recomendada de entregar JUNTOS a otra persona para instalarlo en un iPhone es **TestFlight**:

1. Compilar y firmar la aplicación iOS con un certificado Apple Distribution y un perfil App Store.
2. Subir el IPA a App Store Connect (por ahora, el workflow genera el IPA como artefacto; la subida a TestFlight se hace desde Transporter o App Store Connect).
3. Completar la información de beta y enviar la primera build para revisión de TestFlight externo.
4. Invitar al compañero por correo o enlace público. La otra persona instala la app gratuita TestFlight y acepta la invitación.

Las builds de TestFlight caducan a los 90 días. La primera build distribuida a testers externos requiere revisión de Apple.

## Requisitos de Apple

- Cuenta activa de Apple Developer Program.
- App ID explícito con el Bundle ID `com.bonillamarquezpablo.juntos`.
- Apple Team ID (10 caracteres).
- Certificado **Apple Distribution** exportado como fichero P12.
- Perfil de aprovisionamiento **App Store** que coincida con el Bundle ID.
- Destino mínimo configurado: iOS 15.0.
- Xcode en macOS. Godot exporta el proyecto de iOS y usa Xcode para generar el paquete firmado.

No se deben guardar certificados, perfiles, claves privadas ni contraseñas en Git.

## Workflow de GitHub Actions

El workflow manual `.github/workflows/ios-testflight.yml` usa estos secretos del repositorio:

- `IOS_APP_STORE_TEAM_ID`: Team ID de Apple.
- `IOS_DISTRIBUTION_CERTIFICATE_BASE64`: certificado Apple Distribution en P12 codificado en Base64.
- `IOS_DISTRIBUTION_CERTIFICATE_PASSWORD`: contraseña del P12.
- `IOS_APP_STORE_PROFILE_BASE64`: perfil App Store `.mobileprovision` codificado en Base64.
- `IOS_KEYCHAIN_PASSWORD`: contraseña temporal para el llavero del runner.

Cuando todos estén configurados, ejecuta **Actions → iOS TestFlight IPA → Run workflow** en la rama de desarrollo. El workflow valida el perfil, importa el certificado en un llavero temporal, ejecuta pruebas, exporta el IPA, verifica su firma y publica el artefacto `Juntos-iOS-TestFlight-IPA`. El llavero y los ficheros temporales de firma se eliminan al terminar.

El workflow no sube automáticamente el IPA a App Store Connect ni invita testers. Ese paso se mantiene manual hasta que la cuenta de App Store Connect y sus credenciales de distribución estén configuradas.

## Alternativa: Ad Hoc

Para instalar directamente un IPA sin TestFlight, cada iPhone debe estar registrado por su UDID en el Apple Developer account y añadido al perfil Ad Hoc. Es una opción más incómoda cuando se comparte con otra persona o se cambia de dispositivo.

## Juego cooperativo entre Android y iPhone

Android e iOS ejecutan la misma lógica del juego y usan el mismo protocolo online WebSocket seguro (`wss://`). Ambos jugadores tienen que conectarse al mismo servidor y código de sala. La LAN ENet solo sirve para dispositivos en la misma red Wi-Fi.

**Estado actual:** el cliente WebSocket y las pruebas de servidor están en el proyecto. El servidor público, dominio y TLS todavía deben desplegarse y probarse entre redes externas antes de considerar terminado el cooperativo real por Internet. La exportación iOS tampoco se considera terminada hasta generar e instalar una IPA firmada y probarla en un iPhone físico.

## Validación de iOS sin credenciales

El workflow `.github/workflows/ios-project-validation.yml` exporta el proyecto Xcode y lo compila para iPhone ARM64 sin firmarlo. Esto comprueba la compatibilidad nativa de Godot/Xcode en cada PR, pero no genera una app instalable. La IPA firmada para TestFlight se genera con el workflow `iOS TestFlight IPA` y los secretos Apple indicados arriba.


## Controles compartidos de 0.4.5

La locomoción está desacoplada de su origen de entrada: joystick táctil, teclado, cruceta y stick analógico izquierdo producen el mismo vector de movimiento. El stick derecho o el arrastre táctil de la zona derecha controlan el giro de cámara. Salto y sprint son acciones independientes, de modo que el mismo esquema puede ampliarse con más acciones de mando.

Esta organización no cambia el protocolo de red: cada cliente sigue enviando su movimiento por la misma sesión multijugador. El jugador remoto recibe la posición y orientación replicadas, no eventos táctiles.
