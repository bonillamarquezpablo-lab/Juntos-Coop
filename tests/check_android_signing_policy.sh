#!/usr/bin/env bash
set -euo pipefail

WORKFLOW=".github/workflows/android-debug.yml"
IGNORE_FILE=".gitignore"

fail() {
  echo "ANDROID_SIGNING_POLICY: FAIL: $1" >&2
  exit 1
}

test -s "$WORKFLOW" || fail "No existe el workflow Android."
test -s "$IGNORE_FILE" || fail "No existe .gitignore."

# A signing key must never be recreated or restored from a dependency cache.
if grep -Eq 'actions/cache@|keytool[[:space:]]+-genkeypair|juntos-android-debug-keystore-v1|debug\.keystore' "$WORKFLOW"; then
  fail "Se ha reintroducido una caché o generación automática del keystore."
fi

# Require a persistent keystore and a pinned certificate fingerprint.
for marker in \
  "ANDROID_SIGNING_KEYSTORE_BASE64" \
  "ANDROID_SIGNING_KEYSTORE_PASSWORD" \
  "ANDROID_SIGNING_KEY_ALIAS" \
  "ANDROID_SIGNING_CERT_SHA256" \
  "keytool -certreq" \
  "apksigner" \
  "ACTUAL_SIGNER" \
  "EXPECTED_SIGNER"; do
  grep -Fq "$marker" "$WORKFLOW" || fail "Falta la protección requerida: $marker"
done

# Signing material may not be committed to the repository.
if git ls-files | grep -Ei '(^|/)[^/]+\.(keystore|jks|p12|pfx|mobileprovision|der|csr)$' >/dev/null; then
  fail "Hay material de firma o certificado versionado en Git."
fi

# Keep local signing files out of future commits.
for pattern in "*.keystore" "*.jks" "*.p12" "*.pfx" "*.der" "*.csr" "*.mobileprovision"; do
  grep -Fq "$pattern" "$IGNORE_FILE" || fail "Falta la exclusión de .gitignore: $pattern"
done

echo "ANDROID_SIGNING_POLICY: PASS"
