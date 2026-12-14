"""Align, test-sign and verify a local Godot APK; never use this key for distribution updates.
A one-off certificate is made for local installation. For a stable release identity, sign
Ashbell-unsigned.apk yourself with your own backed-up Android signing key instead.
"""

import os
import secrets
import subprocess
import sys
from pathlib import Path
from tempfile import TemporaryDirectory

BASE = Path(__file__).resolve().parents[1] / ".cache/android"
APK = BASE / "Ashbell.apk"


def test_sign():
    sdk = os.getenv("ANDROID_HOME") or os.getenv("ANDROID_SDK_ROOT")
    if not sdk:
        raise SystemExit("Set ANDROID_HOME to your Android SDK root.")
    tools = Path(sdk) / "build-tools" / os.getenv("ANDROID_BUILD_TOOLS", "35.0.0")
    win = sys.platform == "win32"
    zipalign = tools / ("zipalign.exe" if win else "zipalign")
    signer = tools / ("apksigner.bat" if win else "apksigner")
    original = BASE / "Ashbell-unsigned.apk"
    for p in (original, zipalign, signer):
        if not p.exists():
            raise SystemExit("Missing file: " + str(p))
    with TemporaryDirectory(prefix="ashbell-") as d:
        key = Path(d) / "local.p12"
        secret = secrets.token_hex(24)
        env = dict(os.environ, ASHBELL_ONE_TIME_PASSWORD=secret)

        def run(*argv):
            subprocess.run([str(a) for a in argv], check=True, env=env)

        aligned = Path(d) / "aligned.apk"
        run(zipalign, "-P", "16", "-f", "4", original, aligned)
        run(
            "keytool",
            "-genkeypair",
            "-keystore",
            key,
            "-alias",
            "ashbell",
            "-storetype",
            "PKCS12",
            "-keyalg",
            "RSA",
            "-keysize",
            "3072",
            "-validity",
            "10000",
            "-dname",
            "CN=Ashbell Local Test Build, O=Veyra",
            "-storepass:env",
            "ASHBELL_ONE_TIME_PASSWORD",
            "-keypass:env",
            "ASHBELL_ONE_TIME_PASSWORD",
            "-noprompt",
        )
        run(
            signer,
            "sign",
            "--ks",
            key,
            "--ks-key-alias",
            "ashbell",
            "--ks-pass",
            "env:ASHBELL_ONE_TIME_PASSWORD",
            "--v4-signing-enabled",
            "false",
            "--out",
            APK,
            aligned,
        )
        run(signer, "verify", "--verbose", "--print-certs", APK)
        run(zipalign, "-c", "-P", "16", "4", APK)
    print("Verified:", APK.name, APK.stat().st_size, "bytes (one-off local signature)")


if __name__ == "__main__":
    test_sign()
