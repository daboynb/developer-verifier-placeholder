#!/bin/sh
# Needs ANDROID_HOME and a JDK. On Windows, run it from Git Bash.
set -eu
cd "$(dirname "$0")"

apk=developer-verifier-v3000000000000.apk
keystore=$HOME/.android/debug.keystore
tools=$(ls -d "$ANDROID_HOME"/build-tools/* | sort -V | tail -n 1)
platform=$(ls -d "$ANDROID_HOME"/platforms/android-* | sort -V | tail -n 1)

# CI runners have no debug key, so create the one Android Studio would.
if [ ! -f "$keystore" ]; then
    mkdir -p "$(dirname "$keystore")"
    keytool -genkeypair -keystore "$keystore" -storepass android -alias androiddebugkey \
        -keyalg RSA -keysize 2048 -validity 10950 -dname "CN=Android Debug,O=Android,C=US"
fi

"$tools/aapt2" link -I "$platform/android.jar" --manifest AndroidManifest.xml -o unaligned.apk
"$tools/zipalign" -f 4 unaligned.apk "$apk"
rm unaligned.apk
# The jar, because the apksigner wrapper is a .bat on Windows.
java -jar "$tools/lib/apksigner.jar" sign --v4-signing-enabled false \
    --ks "$keystore" --ks-pass pass:android "$apk"

# Fail if a dependency or any code ever finds its way back in.
if unzip -l "$apk" | grep -E '\.(dex|so)$'; then
    echo "error: $apk contains code" >&2
    exit 1
fi
java -jar "$tools/lib/apksigner.jar" verify --print-certs "$apk"
ls -l "$apk"
