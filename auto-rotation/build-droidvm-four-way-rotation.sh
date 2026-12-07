#!/usr/bin/env bash
set -euo pipefail

# Usage:
#   bash build-droidvm-four-way-rotation.sh [source_dir] [output.apk] [installed-v15.apk]
# Set JAVA_HOME, ANDROID_HOME, and optionally GRADLE, DROIDVM_VERSION_CODE,
# ANDROID_BUILD_TOOLS, or DROIDVM_DEBUG_KEYSTORE for a different WSL setup.
source_dir=$(realpath "${1:-/root/DroidVM-app}")
output=$(realpath -m "${2:-$PWD/DroidVM-v16-four-way-rotation-arm64.apk}")
installed_apk=
if [[ -n ${3:-} ]]; then
    installed_apk=$(realpath -e "$3")
fi

export JAVA_HOME="${JAVA_HOME:-/root/jdk21}"
export ANDROID_HOME="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-/root/android-sdk}}"
gradle="${GRADLE:-/root/gradle-9.6.0/bin/gradle}"
version_code="${DROIDVM_VERSION_CODE:-16}"
build_tools="${ANDROID_BUILD_TOOLS:-$ANDROID_HOME/build-tools/36.0.0}"
keystore="${DROIDVM_DEBUG_KEYSTORE:-$HOME/.android/debug.keystore}"
if [[ ! -x $gradle && -x $source_dir/gradlew ]]; then
    gradle="$source_dir/gradlew"
fi

if [[ $output == "$installed_apk" || $output == "$source_dir/app/build/outputs/apk/debug/app-debug.apk" ]]; then
    echo "Choose a separate output APK path." >&2
    exit 1
fi
if [[ $gradle == /* && ! -x $gradle ]]; then
    echo "Gradle launcher is unavailable: $gradle" >&2
    exit 1
fi
if [[ ! -x $JAVA_HOME/bin/java || ! -d $ANDROID_HOME ]]; then
    echo "Set JAVA_HOME to your JDK and ANDROID_HOME to your Android SDK." >&2
    exit 1
fi

activity="$source_dir/app/src/main/java/cn/classfun/droidvm/ui/vm/display/nativedisplay/display/VMNativeDisplayActivity.java"
python3 - "$activity" <<'PY'
from pathlib import Path
import sys

source_path = Path(sys.argv[1])
source = source_path.read_text()
old = """            orientation = guestHeight > guestWidth ? ActivityInfo.SCREEN_ORIENTATION_PORTRAIT
                : ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE;"""
new = """            // The Windows panel starts in landscape. The scanout buffer transform
            // straightens the desktop, while this selects the matching handset posture.
            if (guestHeight > guestWidth) {
                orientation = guestRotation == 3 ? ActivityInfo.SCREEN_ORIENTATION_REVERSE_PORTRAIT
                    : ActivityInfo.SCREEN_ORIENTATION_PORTRAIT;
            } else {
                orientation = guestRotation == 2 ? ActivityInfo.SCREEN_ORIENTATION_REVERSE_LANDSCAPE
                    : ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE;
            }"""
if source.count(new) == 1:
    print("Four-way orientation fix already applied.")
elif source.count(old) == 1:
    source_path.write_text(source.replace(old, new))
    print("Applied four-way orientation fix.")
else:
    raise SystemExit("The source tree does not match the rotation fix baseline.")
PY

cd "$source_dir"
"$gradle" --offline --console=plain :app:assembleDebug "-PdroidvmVersionCode=$version_code"
compiled="$source_dir/app/build/outputs/apk/debug/app-debug.apk"
mkdir -p "$(dirname "$output")"

if [[ -z $installed_apk ]]; then
    cp -- "$compiled" "$output"
else
    python3 - "$compiled" "$installed_apk" "$output" "$build_tools" "$JAVA_HOME/bin/java" "$keystore" <<'PY'
from hashlib import sha256
from pathlib import Path
import shutil
import subprocess
import sys
from tempfile import TemporaryDirectory
from zipfile import ZipFile

compiled, installed, output, tools, java, keystore = map(Path, sys.argv[1:])
signer = (java, "-jar", tools / "lib/apksigner.jar")


def run(*args):
    return subprocess.check_output(list(map(str, args)), text=True)


def certificate(apk):
    return next(line for line in run(*signer, "verify", "--print-certs", apk).splitlines()
                if "certificate SHA-256 digest" in line)


with TemporaryDirectory(prefix="droidvm-rotation-") as tmp:
    unsigned, aligned, signed = (Path(tmp) / name for name in ("unsigned.apk", "aligned.apk", "signed.apk"))
    with ZipFile(compiled) as built, ZipFile(installed) as baseline, ZipFile(unsigned, "w") as package:
        preserved = {name for name in baseline.namelist()
                     if name.startswith(("assets/prebuilts/", "assets/bin/", "lib/")) and not name.endswith("/")}
        if not preserved or not preserved.issubset(built.namelist()):
            raise SystemExit("The installed APK and source tree use different native package layouts.")
        baseline_hashes = {name: sha256(baseline.read(name)).digest() for name in preserved}
        for entry in built.infolist():
            if entry.filename.startswith("META-INF/") and entry.filename.rsplit(".", 1)[-1] in {"RSA", "SF", "DSA", "EC", "MF"}:
                continue
            data = baseline.read(entry.filename) if entry.filename in preserved else built.read(entry.filename)
            entry.extra = b""
            package.writestr(entry, data)

    run(tools / "zipalign", "-f", "-P", "16", "4", unsigned, aligned)
    run(*signer, "sign", "--ks", keystore, "--ks-key-alias", "androiddebugkey",
        "--ks-pass", "pass:android", "--key-pass", "pass:android",
        "--v4-signing-enabled", "false", "--out", signed, aligned)
    run(tools / "zipalign", "-c", "-P", "16", "4", signed)
    if certificate(signed) != certificate(installed):
        raise SystemExit("The debug keystore does not match the installed APK certificate.")
    with ZipFile(signed) as package:
        if any(sha256(package.read(name)).digest() != digest for name, digest in baseline_hashes.items()):
            raise SystemExit("The native payload changed during repackaging.")
    shutil.copyfile(signed, output)
    print(f"Preserved {len(preserved)} native files and verified the APK signature.")
PY
fi

printf 'APK: %s\n' "$output"
