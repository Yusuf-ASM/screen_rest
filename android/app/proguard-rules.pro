# Keep flutter_background_service classes
-keep class id.flutter.flutter_background_service.** { *; }

# Keep flutter_local_notifications classes
-keep class com.dexterous.flutterlocalnotifications.** { *; }

# flutter_local_notifications serialises its notification models with Gson and
# ships no consumer rules of its own. Gson resolves generic types through
# TypeToken at runtime, which needs the generic signature and annotations that
# R8 strips by default — without these, notification actions break in release
# builds only.
-keepattributes Signature
-keepattributes *Annotation*
-keep class com.google.gson.** { *; }
-keep class * extends com.google.gson.reflect.TypeToken
-dontwarn sun.misc.**

# Keep notification action receivers
-keep class * extends android.content.BroadcastReceiver { *; }
