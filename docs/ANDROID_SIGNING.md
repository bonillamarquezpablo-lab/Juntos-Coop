# Firma Android: identidad fija y recuperación

## Objetivo

Los APK de vista previa de JUNTOS deben conservar el mismo identificador de aplicación `com.juntoscoop.game.preview` y la misma clave privada entre compilaciones. Android solo permite actualizar una instalación cuando coinciden el identificador de paquete y el certificado firmante (salvo mecanismos especiales de rotación que aquí no se han configurado).

**Nuevo certificado permanente de JUNTOS Preview:** SHA-256 `e6f51f56524150f7d8228d8fc80144da5b2982c67b2eadbe61f56bdf1b858e35`. Alias: `juntos-preview`. La clave privada es nueva porque la clave efímera generada en la PR #7 no se puede recuperar desde el APK ni desde los registros.

El workflow no crea claves automáticamente, no usa una caché como fuente de verdad y falla antes de exportar si falta la clave o el certificado no coincide. Así se evita publicar accidentalmente un APK firmado con otra identidad.

## Migración sin desinstalar desde 0.8.1/0.8.2/0.8.5

Las claves temporales de las primeras builds no se han podido recuperar. El certificado permanente actual `e6f51f56524150f7d8228d8fc80144da5b2982c67b2eadbe61f56bdf1b858e35` no puede actualizar una instalación antigua que conserva el certificado temporal. Para evitar pedir al usuario que desinstale la aplicación y pierda potencialmente el perfil local, la versión 0.8.6 cambia el identificador Android de `com.juntoscoop.game.preview.motion` a `com.juntoscoop.game.preview`. Android la trata como una segunda aplicación: la anterior permanece instalada con todos sus datos y la nueva puede instalarse en paralelo. El perfil privado no se copia automáticamente entre ambas. Las versiones posteriores deben conservar `com.juntoscoop.game.preview` y el certificado permanente indicado arriba.

## Secretos obligatorios del repositorio

En GitHub: **Settings → Secrets and variables → Actions → New repository secret**. El único secreto obligatorio es:

- `DEBUG_KEYSTORE_BASE64`: contenido completo del archivo `JUNTOS_ANDROID_KEYSTORE_BASE64.txt`.

El secreto `PASSWORD` es opcional. Si está vacío o no existe, el workflow recupera la contraseña desde `ci/android-signing-password.enc`. Ese archivo contiene únicamente un sobre cifrado; el descifrado se deriva del keystore que llega mediante `DEBUG_KEYSTORE_BASE64`. La contraseña no está guardada en texto claro en el repositorio.

El alias queda fijado en el workflow como `juntos-preview`. La contraseña de clave y keystore es la misma. No guardar el archivo keystore, la contraseña ni el Base64 en el repositorio, issues, logs o commits.

### Obtener el Base64

Linux/macOS:

```bash
base64 -w 0 juntos-preview-signing.keystore
```

macOS (si `-w` no está disponible):

```bash
base64 < juntos-preview-signing.keystore | tr -d '\n'
```

PowerShell:

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes(".\juntos-preview-signing.keystore"))
```

Pegar la salida directamente como valor del secreto `DEBUG_KEYSTORE_BASE64`. No pegarla en el chat ni en un archivo versionado. No hace falta configurar `PASSWORD`: el workflow dispone de una copia cifrada ligada al keystore.

## Comprobación local antes de configurar los secretos

```bash
keytool -list -v -keystore Juntos-Android-Preview.p12 -alias juntos-preview
```

Verificar que el SHA256 del certificado sea exactamente el indicado arriba. El alias de ejemplo solo es válido si coincide con el alias real de la clave.

## Recuperación y rotación

- La clave privada no se puede reconstruir a partir de un APK ni de su certificado público.
- Si no se conserva el keystore correspondiente al SHA-256 fijado, hay que recuperar una copia de seguridad o localizar la clave en el entorno/caché histórico donde se creó. No generar otra y llamarla igual.
- Si la clave original se ha perdido definitivamente, una nueva clave no permitirá actualizar las instalaciones existentes de esta línea. Habrá que planificar una migración explícita, con cambio de identidad de paquete o reinstalación y pérdida potencial de datos locales.
- Para una rotación futura, crear y documentar un procedimiento de firma/rotación compatible con Android; no cambiar el fingerprint esperado de forma improvisada.
- Mantener al menos dos copias cifradas y separadas de la clave privada, con acceso restringido. No usar la caché de GitHub Actions como copia de seguridad.

## Alcance

Esta configuración corresponde al APK Android de vista previa `com.juntoscoop.game.preview`, no a una clave de publicación de Google Play. La clave privada se entrega fuera del repositorio y debe conservarse en al menos dos copias cifradas. GitHub Actions la recibe únicamente mediante el secreto `DEBUG_KEYSTORE_BASE64`; la contraseña se recupera mediante un sobre cifrado e íntegro ligado a ese mismo keystore. La firma de producción debe tener su propio keystore/upload key y secretos separados. La firma de iOS usa certificados y perfiles Apple independientes.
