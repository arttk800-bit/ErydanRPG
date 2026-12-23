#!/usr/bin/env bash
# Package the published ARM64 app using the same library layout as 0.1.1.
set -euo pipefail
export PATH="$ANDROID_HOME/build-tools/36.0.0:$PATH"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/res/values"
root=Release/net10.0-android/android-arm64
sed 's/android:extractNativeLibs="true"/android:extractNativeLibs="false"/;s/android:label="Eirdan"/android:label="@string\/app_name"/' \
    "prototype/Android/obj/$root/AndroidManifest.xml" > "$work/AndroidManifest.xml"
echo '<resources><string name="app_name">Eirdan</string></resources>' > "$work/res/values/strings.xml"
aapt2 compile --dir "$work/res" -o "$work/res.zip"
aapt2 link -I "$ANDROID_HOME/platforms/android-36/android.jar" --manifest "$work/AndroidManifest.xml" \
    -o "$work/base.apk" "$work/res.zip"
python3 - "$work/base.apk" "prototype/Android/bin/$root/publish/org.eirdan.tactics.apk" <<'PY'
import sys,zipfile
with zipfile.ZipFile(sys.argv[1],"a") as out,zipfile.ZipFile(sys.argv[2]) as src:
    for name in src.namelist():
        if name.startswith("lib/") or name.endswith(".dex"):
            out.writestr(name,src.read(name),compress_type=zipfile.ZIP_STORED)
        elif name not in ("resources.arsc","AndroidManifest.xml") and not name.startswith("META-INF/"):
            raise ValueError(f"New app resource requires packaging support: {name}")
PY
zipalign -f -P 16 4 "$work/base.apk" "$1"
zipalign -c -P 16 4 "$1"
bash prototype/verify-startup.sh "$1"
