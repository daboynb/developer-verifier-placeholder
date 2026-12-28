# If you wanna help me

<a href="https://www.buymeacoffee.com/daboynb" target="_blank"><img src="https://cdn.buymeacoffee.com/buttons/default-orange.png" alt="Buy Me A Coffee" height="41" width="174"></a>

# Download

**[Get the APK from the Releases page](../../releases/latest)** — it is not in the file list above.

# Instructions
Already have an older placeholder? You can keep it, it works the same. If you want the new one, uninstall the
old one first: it was signed with a different key.

1) Download the APK from the [Releases page](../../releases/latest).
2) Install it.

Enjoy!

If Google tries to replace the APK with the updated Developer Verifier app, it will fail due to a signature mismatch.

# Troubleshooting

Nearly every issue opened on this repo is the same one, in one of two shapes:

- `App not installed as package conflicts with an existing package` — installing by tapping the APK
- `INSTALL_FAILED_UPDATE_INCOMPATIBLE: Existing package com.google.android.verifier signatures do not match newer version` — installing via adb

Both mean that either the real Developer Verifier or a placeholder older than v3000000000001 is still on
your device. Android refuses to replace a package with one signed by a different key ([AOSP](https://cs.android.com/android/platform/superproject/main/+/main:frameworks/base/core/java/android/content/pm/PackageManager.java):
*"a previously installed package of the same name has a different signature than the new package"*).

Whether this is fixable **depends on how the Verifier got onto your device**, and that differs
between vendors and Android builds. Run the triage below to find out which case you are in.

## Step 0 — set up adb (skip if you already have it)

1. Download [Platform Tools](https://developer.android.com/tools/releases/platform-tools), unzip it, put the APK in that folder and open a terminal there.
2. On the phone, tap **Build number** 7 times (Settings → About phone; on Samsung → Software information), then enable **USB debugging** in Developer options.
3. Samsung: turn off **Auto Blocker** first. Xiaomi: also enable **Install via USB**.
4. Plug in the phone, run `adb devices` and accept the prompt on the phone. It must say `device`, not `unauthorized`.

Running from the unzipped folder, type `./adb` (Linux/macOS) or `.\adb.exe` (Windows) instead of `adb` in every command below.

## Step 1 — run the triage

```
adb shell pm list packages -u verifier
adb uninstall com.google.android.verifier
adb shell pm list packages -u verifier
```

If the first command prints nothing, the Verifier isn't on your device: skip straight to the install command in step 2.

Do **not** add `--user 0`. By default `adb uninstall` removes the package for *every* user on the
device, which is what you want — `--user 0` only touches the primary profile and is the reason many
people get stuck with `Failure [not installed for 0]`.

## Step 2 — read what it answered

**`Success`** → the Verifier was an ordinary updatable app and is now really gone. Install the placeholder:

```
adb install -r -d developer-verifier-v3000000000001.apk
```

**Anything other than `Success`, while step 1 still lists the package** → the Verifier is
preinstalled as a system component. On modern Pixel and Samsung builds (Android 16) it is baked in,
so the uninstall does not really remove it — you'll see one of:

- `Failure [not installed for 0]`
- `Failure [DELETE_FAILED_INTERNAL_ERROR]`
- the command "succeeds" but only strips *updates*, and `pm list` still shows
  `com.google.android.verifier` (often together with `com.google.android.verifier.overlay`)

All of these are the same case. Android never actually deletes a system package: it marks it
`installed=false` for the user and keeps the package record *and its original signature* in the
package database ([AOSP `DeletePackageHelper`](https://cs.android.com/android/platform/superproject/main/+/main:frameworks/base/services/core/java/com/android/server/pm/DeletePackageHelper.java)).
Any differently signed APK is rejected from then on. There is no non-root workaround — please do not
open an issue for this. On older builds (Android 13, e.g. OnePlus) the same package is usually an
ordinary app and uninstalls cleanly, so it really does vary by device.

Both outcomes have been reported on similar hardware, so do not assume from someone else's report:
run the commands above on your own device.

## Notes

| Situation | What to do |
|---|---|
| No PC available | Use [Shizuku](https://shizuku.rikka.app/) + aShell to run the same commands on-device |
| `adb shell pm install file.apk` says `Unable to open file` | Wrong command. `adb shell pm` cannot see files on your computer — use `adb install` |
| Samsung | Also uninstall it inside Knox Secure Folder (Secure Folder → Settings → Apps), and turn off Settings → Security and privacy → **Auto Blocker** |
| "Verify apps over USB" in Developer options | Turning it off does not fix a signature mismatch. Only step 2 decides the outcome |

## Changed your mind?

To bring the real Developer Verifier back:

```
adb uninstall com.google.android.verifier
adb shell cmd package install-existing com.google.android.verifier
```

## VirusTotal flags the APK

Some engines report `Android.Riskware.Repack.*`. This is a false positive: the APK contains no code
at all — just a manifest, see [`AndroidManifest.xml`](AndroidManifest.xml).
Heuristics fire because it declares a Google package name while being signed with a different key,
which is precisely the point of a placeholder. [Build it yourself](#build) if you prefer.

## Build

You need a JDK and the Android SDK, with `ANDROID_HOME` pointing at the SDK. On Windows, use Git Bash.

```
sh build.sh
```

The APK is signed with your own debug key, or with the key in `KEYSTORE_FILE` and `KEYSTORE_PASSWORD` if
you set them. To replace a placeholder signed with a different key, uninstall the old one first.

# Changelog :

- v3000000000001: Built with `aapt2` instead of Gradle. The APK no longer bundles the Kotlin and AndroidX
  libraries, and shrinks from 1.5 MB to 12.6 KB.
  Signed with a new, permanent key: uninstall the previous version before installing this one. If you
  already have the placeholder you can keep it, it blocks the app just as well.
  Thanks to [s1204IT](https://github.com/s1204IT) and [ITESaurabh](https://github.com/ITESaurabh).
- v3000000000000: Initial release. `versionName` is `3000000000000` — it is a free-form string, so it
  can be arbitrarily large. `versionCode` was `2000000000`: it is a 32-bit integer, and
  [the greatest value Google Play allows is 2100000000](https://developer.android.com/studio/publish/versioning).
  The signature mismatch is what blocks the update.
