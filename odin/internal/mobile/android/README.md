# Android skeleton — `internal/mobile/android` (Scaffold Studio shape)

This folder maps to the Go reference's `reference/go/internal/mobile/android/`
(which is Kotlin/Gradle-based). The Odin port keeps the same mobile role
but is **Java-first**: Java Activity + Android XML layout own the views,
an Odin shared library owns the logic, Gradle packages the APK. It follows
**Android Scaffold Studio's conventions** (`runtime = java_xml_odin_jni`).
No Kotlin is used.

Desktop stays the priority; this proves the mobile path plugs into the
same core rules (counter inc/dec/reset, Reset-disabled-at-zero) with no
new logic inventions.

## Layout

| Path | Role |
|---|---|
| `settings.gradle`, `build.gradle`, `gradle.properties`, `app/build.gradle` | Gradle 8.7.3 / AGP shape mirroring Scaffold's templates (compileSdk 36, targetSdk 34, minSdk 29 for the Odin JNI runtime, Java 17) |
| `app/src/main/AndroidManifest.xml` | Launcher `MainActivity` |
| `app/src/main/res/layout/activity_main.xml` | Counter layout as XML — the Android twin of `odin/examples/counter-native` |
| `app/src/main/java/com/uibuild/example/MainActivity.java` | Hand-written Activity: wires clicks → `NativeBridge` |
| `app/src/main/java/com/uibuild/example/NativeBridge.java` | `loadLibrary("uibuild")` + one native method |
| `app/src/main/odin/jni.odin` | `JNI_OnLoad` registers `counterApply`; rules in Odin |
| `app/src/main/lib/<abi>/libuibuild.so` | Built Odin library goes here (not committed) |

## Build (when you have the Android toolchain)

Prereqs (Scaffold Studio's pinned set): JDK 21, Android SDK + NDK 30,
Gradle 9.x, Odin latest. Run from this directory
(`odin/internal/mobile/android`):

```sh
# 1. Build the Odin shared library per ABI
odin build app/src/main/odin -build-mode:shared -target:android_arm64 -out:libuibuild.so
mkdir -p app/src/main/lib/arm64-v8a && cp libuibuild.so app/src/main/lib/arm64-v8a/

# 2. Build/install/launch with Gradle (or via Scaffold Studio's CLI)
gradle :app:assembleDebug
adb install app/build/outputs/apk/debug/app-debug.apk
adb shell am start -n com.uibuild.example/.MainActivity
```

In a real project you would not hand-write this directory: Scaffold Studio
generates it from a model with `"runtime": "java_xml_odin_jni"` (see
Android-Scaffold-Studio `templates/` + `samples/`), and `asstudio build /
install / run / logcat` drives the loop. The files here are the *output
shape* of such a generation, trimmed to the counter, so the port and the
Studio stay compatible by construction.

## Status

Skeleton: sources are complete and XML is well-formed (CI checks), but no
APK has been built in this environment (no SDK/NDK here) and the `.so` is
built on the user's Windows/Android setup. Next steps, in order:

1. Build `libuibuild.so` for `arm64-v8a` + `x86_64` (emulator), assemble APK.
2. Grow the JNI surface toward Scaffold's file-backed JSON bridge when
   payloads outgrow two ints (scene JSON over `dispatch` is the natural fit).
3. `odin_native_activity` variant: Odin-owned window via
   `core:sys/android/native_app_glue`, painting the same render commands —
   the long-term "pure Odin mobile UI" path, after the desktop GPU backend.
