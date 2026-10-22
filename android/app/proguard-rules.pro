# androidx.window extensions/sidecar classes are provided by the device at
# runtime, not bundled in the APK. Suppress R8 missing-class errors for them.
-dontwarn androidx.window.extensions.**
-dontwarn androidx.window.sidecar.**
