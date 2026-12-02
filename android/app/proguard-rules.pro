# Keep the local-notifications plugin's models, which are used reflectively
# when a scheduled notification is restored after a reboot.
-keep class com.dexterous.** { *; }

# Drift/sqlite3 load their native library by name.
-keep class org.sqlite.** { *; }

# Flutter's own deferred-components hooks, absent in a plain app build.
-dontwarn io.flutter.embedding.engine.deferredcomponents.**

# flutter_local_notifications stores each scheduled reminder as Gson JSON and
# reads it back in ScheduledNotificationReceiver when the alarm fires, using a
# TypeToken subclass. R8 (full mode since AGP 8) strips the generic signature
# unless told not to, the read throws inside the receiver, and the reminder is
# never shown: zonedSchedule succeeds, pendingNotificationRequests() looks
# healthy, and nothing ever arrives in a release build. These are Gson's own
# rules, as the plugin's README requires for release builds.
-keepattributes Signature
-keepattributes *Annotation*
-dontwarn sun.misc.**
-keep class * extends com.google.gson.TypeAdapter
-keep class * implements com.google.gson.TypeAdapterFactory
-keep class * implements com.google.gson.JsonSerializer
-keep class * implements com.google.gson.JsonDeserializer
-keepclassmembers,allowobfuscation class * {
  @com.google.gson.annotations.SerializedName <fields>;
}
-keep,allowobfuscation,allowshrinking class com.google.gson.reflect.TypeToken
-keep,allowobfuscation,allowshrinking class * extends com.google.gson.reflect.TypeToken

# Crash reports (docs/features/19-crash-reports.md CR7, 2026-12-02): Hazri's
# own Android classes keep their names, and every class keeps its source file
# and line numbers, so a trace from Reminders.kt, PlayCore.kt or MainActivity
# reads as written without uploading a mapping file. The Crashlytics Gradle
# plugin that would upload one is not used: it cannot be compiled or tried
# from a session's sandbox (no Google Maven), and a wrong version breaks the
# release build.
-keepattributes SourceFile,LineNumberTable
-keepnames class app.hazri.** { *; }
