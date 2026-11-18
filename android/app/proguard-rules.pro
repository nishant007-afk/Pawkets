# Flutter-specific ProGuard rules
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Google Play Services
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.android.gms.**

# Google Play Core (deferred components — not used but referenced by Flutter embedding)
-dontwarn com.google.android.play.core.splitcompat.**
-dontwarn com.google.android.play.core.splitinstall.**
-dontwarn com.google.android.play.core.tasks.**

# Google AdMob
-keep class com.google.ads.** { *; }

# Flutter Secure Storage
-keep class com.it_nomads.fluttersecurestorage.** { *; }

# Keep data classes for JSON serialization
-keep class habit_pet.models.** { *; }

# Suppress warnings for missing annotations
-dontwarn javax.annotation.**

# Flutter Local Notifications & Background Alarm Receivers
-keep class com.dexterous.** { *; }
-dontwarn com.dexterous.**
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-dontwarn com.dexterous.flutterlocalnotifications.**

# Gson persistence rules for ScheduledNotificationReceiver
-keep class sun.misc.Unsafe { *; }
-keep class com.google.gson.** { *; }
-dontwarn com.google.gson.**
-keep class com.dexterous.flutterlocalnotifications.models.** { *; }
-keepclassmembers class * extends java.lang.Enum { *; }
-keepattributes *Annotation*,Signature,InnerClasses,EnclosingMethod
