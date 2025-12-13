# Préserve toutes les classes de TensorFlow Lite
-keep class org.tensorflow.** { *; }
-dontwarn org.tensorflow.**

# Préserve toutes les classes GPU de TFLite (celles qui posent problème)
-keep class org.tensorflow.lite.gpu.** { *; }
-dontwarn org.tensorflow.lite.gpu.**

# Préserve les classes utilisées par réflexion
-keep class * extends java.lang.annotation.Annotation
-keepattributes *Annotation*

# Préserve toutes les classes natives (souvent nécessaires pour JNI)
-keepclassmembers class * {
    native <methods>;
}
