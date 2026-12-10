#!/usr/bin/env python3
"""Decrypt the Android keystore password using the protected keystore blob as the key."""
from __future__ import annotations
import base64, hashlib, hmac, subprocess, sys
from pathlib import Path

PREFIX = b"JUNTOS-ANDROID-PASSWORD-ENVELOPE-V1\\n"
if len(sys.argv) != 3:
    raise SystemExit("usage: decrypt_android_signing_password.py KEYSTORE ENVELOPE")
keystore_path, envelope_path = map(Path, sys.argv[1:])
keystore = keystore_path.read_bytes()
try:
    payload = base64.b64decode(envelope_path.read_text(encoding="ascii").strip(), validate=True)
except Exception as exc:
    raise SystemExit("Invalid encrypted signing-password envelope") from exc
if len(payload) < 16 + 32 + 16 or (len(payload) - 16 - 32) % 16 != 0:
    raise SystemExit("Invalid encrypted signing-password envelope length")
iv, ciphertext, tag = payload[:16], payload[16:-32], payload[-32:]
master = hashlib.sha512(b"JUNTOS-ANDROID-PASSWORD-ENVELOPE-V1\\0" + keystore).digest()
enc_key, mac_key = master[:32], master[32:]
expected = hmac.new(mac_key, PREFIX + iv + ciphertext, hashlib.sha256).digest()
if not hmac.compare_digest(tag, expected):
    raise SystemExit("Encrypted signing-password integrity check failed")
result = subprocess.run(
    ["openssl", "enc", "-d", "-aes-256-cbc", "-K", enc_key.hex(), "-iv", iv.hex(), "-nosalt"],
    input=ciphertext, stdout=subprocess.PIPE, stderr=subprocess.PIPE, check=False,
)
if result.returncode != 0:
    raise SystemExit("Could not decrypt signing-password envelope")
sys.stdout.buffer.write(result.stdout)
