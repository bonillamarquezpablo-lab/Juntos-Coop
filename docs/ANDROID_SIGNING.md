# Firma Android: identidad fija y recuperación

## Objetivo

Los APK de vista previa de JUNTOS usan el mismo identificador de aplicación y deben conservar la misma clave privada entre compilaciones. Android solo permite actualizar una instalación cuando coinciden el identificador de paquete y el certificado firmante (salvo mecanismos especiales de rotación que aquí no se han configurado).

**Certificado fijado para la línea 0.8.2:** SHA-256 `ead0af2b65030c0724054e1000eb0b1df3caa4ad460d715e15b702fe95d6dca7`.

El workflow no crea claves automáticamente, no usa una caché como fuente de verdad y falla antes de exportar si falta la clave o el certificado no coincide. Así se evita publicar accidentalmente un APK firmado con otra identidad.

## Secretos obligatorios del repositorio

En GitHub: **Settings → Secrets and variables → Actions → New repository secret**. Configurar:

- `JUNTOS_ANDROID_KEYSTORE_BASE64`: contenido Base64 del archivo keystore que contiene la clave privada del certificado fijado.
- `JUNTOS_ANDROID_KEYSTORE_PASSWORD`: contraseña del keystore.
- `JUNTOS_ANDROID_KEY_ALIAS`: alias exacto de la clave.

La contraseña de la clave debe ser la misma que la del keystore para este preset de Godot. No guardar el archivo keystore, la contraseña ni el Base64 en el repositorio, issues, logs o commits.

### Obtener el Base64

Linux/macOS:

```bash
base64 -w 0 juntos-preview-signing.keystore
```

macOS (si `-w` no está disponible):

```bash
base64 < juntos-preview-signing.keystore | tr -d '\\n'
```

PowerShell:

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes(".\\juntos-preview-signing.keystore"))
```

Pegar la salida directamente como valor del secreto `JUNTOS_ANDROID_KEYSTORE_BASE64`. No pegarla en el chat ni en un archivo versionado.

## Comprobación local antes de configurar los secretos

```bash
keytool -list -v -keystore juntos-preview-signing.keystore -alias androiddebugkey
```

Verificar que el SHA256 del certificado sea exactamente el indicado arriba. El alias de ejemplo solo es válido si coincide con el alias real de la clave.

## Recuperación y rotación

- La clave privada no se puede reconstruir a partir de un APK ni de su certificado público.
- Si no se conserva el keystore correspondiente al SHA-256 fijado, hay que recuperar una copia de seguridad o localizar la clave en el entorno/caché histórico donde se creó. No generar otra y llamarla igual.
- Si la clave original se ha perdido definitivamente, una nueva clave no permitirá actualizar las instalaciones existentes de esta línea. Habrá que planificar una migración explícita, con cambio de identidad de paquete o reinstalación y pérdida potencial de datos locales.
- Para una rotación futura, crear y documentar un procedimiento de firma/rotación compatible con Android; no cambiar el fingerprint esperado de forma improvisada.
- Mantener al menos dos copias cifradas y separadas de la clave privada, con acceso restringido. No usar la caché de GitHub Actions como copia de seguridad.

## Alcance

Esta configuración corresponde al APK Android de vista previa `com.juntoscoop.game.preview.motion`, no a una clave de publicación de Google Play. La firma de producción debe tener su propio keystore/upload key y secretos separados. La firma de iOS usa certificados y perfiles Apple independientes.
