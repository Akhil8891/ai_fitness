# Proguard rules for ultralytics_yolo and dependencies

# Keep java.beans classes (needed for yaml parsing in ultralytics_yolo)
-dontwarn java.beans.**
-keep class java.beans.** { *; }

# Keep org.yaml classes
-dontwarn org.yaml.snakeyaml.**
-keep class org.yaml.snakeyaml.** { *; }

# Keep ultralytics_yolo classes
-dontwarn com.ultralytics.yolo.**
-keep class com.ultralytics.yolo.** { *; }

# Keep tensorflow lite classes
-dontwarn org.tensorflow.lite.**
-keep class org.tensorflow.lite.** { *; }

# Keep native methods
-keepclasseswithmembernames class * {
    native <methods>;
}

# Keep all Flutter related classes
-keep class io.flutter.** { *; }
-dontwarn io.flutter.**
