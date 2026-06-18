# Keep flutter_background_service classes
-keep class id.flutter.flutter_background_service.** { *; }

# Keep flutter_local_notifications classes
-keep class com.dexterous.flutterlocalnotifications.** { *; }

# Keep notification action receivers
-keep class * extends android.content.BroadcastReceiver { *; }
