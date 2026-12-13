# Flutter Engine & Plugin rules
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.embedding.**

# SQLite3 Multiple Ciphers / Drift native JNI hooks
-keep class eu.simonbinder.sqlite3_flutter_libs.** { *; }
-keepclassmembers class * {
    native <methods>;
}

# Flutter Secure Storage / AndroidX Security
-keep class com.it_nomads.fluttersecurestorage.** { *; }
-dontwarn com.google.crypto.tink.**

# Supabase / OkHttp
-dontwarn okhttp3.**
-dontwarn okio.**
-keepnames class okhttp3.** { *; }
