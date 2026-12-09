# Firma estable de Android

Este proyecto no debe generar una clave de firma dentro de GitHub Actions. Un APK Android solo se puede actualizar sobre otro APK con la misma identidad de firma, además de conservar el mismo application ID.

## Política obligatoria

- La clave privada se conserva en una copia de seguridad controlada por el propietario y en GitHub Actions Secrets.
- No se almacena en Git, artefactos, cachés ni archivos de configuración del proyecto.
- El workflow no crea una clave sustitutiva si falta la original.
- Antes y después de exportar, se compara la huella SHA-256 del certificado con la variable fijada en el repositorio.
- Si falta un secreto, la huella cambia o el alias no contiene una clave privada utilizable, el empaquetado falla. No se publica un APK con otra firma.
- En pull requests externos se ejecutan las pruebas, pero no se entrega un APK firmado porque GitHub no expone secretos a esos workflows.

## Configuración única en GitHub

Abre **Settings → Secrets and variables → Actions** del repositorio:

https://github.com/bonillamarquezpablo-lab/Juntos-Coop/settings/secrets/actions

Crea estos tres **Repository secrets**:

| Nombre | Contenido |
|---|---|
| `ANDROID_SIGNING_KEYSTORE_BASE64` | Keystore PKCS12 codificado en Base64, en una sola línea. |
| `ANDROID_SIGNING_KEYSTORE_PASSWORD` | Contraseña del almacén y de la clave privada. |
| `ANDROID_SIGNING_KEY_ALIAS` | Alias de la clave dentro del almacén. |

Crea además esta **Repository variable** (no es secreta; es la huella pública del certificado):

| Nombre | Contenido |
|---|---|
| `ANDROID_SIGNING_CERT_SHA256` | Huella SHA-256 del certificado, 64 caracteres hexadecimales. |

### Crear una clave nueva

Antes de crear otra clave, busca una copia del keystore usado para firmar la versión que tienes instalada. Reutilizar ese fichero y su huella es la única forma sencilla de conservar la capacidad de actualizar esa instalación.

Si no existe una copia recuperable, crea una única clave permanente en un equipo de confianza. No repitas este proceso para cada versión:

```bash
keytool -genkeypair -v \
  -keystore juntos-android-signing.p12 \
  -storetype PKCS12 \
  -alias juntos-preview \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -dname "CN=Juntos Android Preview, O=Juntos, C=ES"
```

Usa la misma contraseña para el almacén y para la clave privada. El workflow valida ambas con esa contraseña.

Obtén la huella pública del certificado:

```bash
keytool -exportcert \
  -alias juntos-preview \
  -keystore juntos-android-signing.p12 \
  -storepass "TU_CONTRASEÑA" \
  -file juntos-android-signing-cert.der

openssl x509 -inform DER \
  -in juntos-android-signing-cert.der \
  -noout -fingerprint -sha256
```

En la variable `ANDROID_SIGNING_CERT_SHA256`, pega solo los 64 dígitos hexadecimales (puedes omitir los dos puntos).

Codifica el almacén para el secreto Base64:

- Linux/macOS: `base64 < juntos-android-signing.p12 | tr -d '\\n'`
- PowerShell: `[Convert]::ToBase64String([IO.File]::ReadAllBytes("juntos-android-signing.p12"))`

Pega el resultado completo en `ANDROID_SIGNING_KEYSTORE_BASE64`. No lo pegues en el código, en un issue ni en un mensaje público. Añade la contraseña y el alias a sus secretos respectivos.

Guarda dos copias cifradas de `juntos-android-signing.p12` y la contraseña en ubicaciones independientes y seguras. La huella pública no permite reconstruir la clave privada.

## Qué comprueba el workflow

1. Comprueba que existen los tres secretos y la huella fijada.
2. Decodifica el almacén únicamente en el directorio temporal del runner, con permisos restringidos.
3. Comprueba que el almacén y el alias se pueden abrir y que la clave privada puede generar una solicitud de certificado.
4. Extrae el certificado público y compara su huella SHA-256 con la variable del repositorio.
5. Exporta el APK usando explícitamente ese almacén y ese alias.
6. Verifica la firma del APK, su huella SHA-256, el alineamiento ZIP y los metadatos de paquete, versión y build.
7. Elimina los ficheros temporales de firma al terminar, incluso si falla un paso.

No se usa `actions/cache` para almacenar material de firma. La caché depende de la rama y del ámbito del workflow; no es un almacén persistente de secretos.

## Transición desde las versiones existentes

Las builds ya generadas tienen estas huellas públicas:

- 0.8.1 / build 20: `f8cacb91463d847134689a7ffcbe8192f7da6665577d5e7c0751d4192177a4ad`.
- 0.8.2 / build 21: `ead0af2b65030c0724054e1000eb0b1df3caa4ad460d715e15b702fe95d6dca7`.

La huella de la 0.8.2 corresponde a la clave creada cuando la caché anterior no estuvo disponible. Si se recupera el keystore exacto de esa build, debe configurarse como clave permanente para que la siguiente versión pueda actualizarla sin desinstalar.

Si no se recupera ese keystore, la nueva clave permanente tendrá otra huella. Android no aceptará una actualización directa sobre la 0.8.2: habrá que desinstalar esa instalación e instalar la nueva. El progreso guardado localmente podría perderse. No se debe cambiar la clave después de fijarla.

## Rotación futura

No regeneres ni reemplaces la clave por una limpieza de caché, un cambio de rama o una renovación de workflow. Una rotación debe planificarse como una migración de firma, con copia de seguridad, compatibilidad de actualización y una comprobación explícita de los dispositivos afectados.
