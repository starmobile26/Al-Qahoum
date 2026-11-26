# Flutter Wrapper
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.**  { *; }
-keep class io.flutter.util.**  { *; }
-keep class io.flutter.view.**  { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.**  { *; }

# Play Core & SplitCompat (Flutter deferred components)
-dontwarn com.google.android.play.core.**

# Firebase
-keepattributes *Annotation*
-keepattributes SourceFile,LineNumberTable
-keep public class * extends java.lang.Exception
-dontwarn com.google.android.gms.**
-dontwarn com.google.firebase.**

# Printing & Mobile Scanner & Audio
-dontwarn net.nfet.flutter.printing.**
-dontwarn com.sun.jna.**
-dontwarn androidx.camera.**
