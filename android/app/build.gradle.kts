plugins {
    id("com.android.application")
    id("kotlin-android")
    id("com.google.gms.google-services")      // plugin Firebase
    id("dev.flutter.flutter-gradle-plugin")  // plugin Flutter
}

android {
    namespace = "com.example.zauthentik"
    compileSdk = 35
    ndkVersion = "27.0.12077973"

    defaultConfig {
        applicationId = "com.example.zauthentik"
        minSdk = 23                                   // ↑ Passer de 21 à 23 pour firebase-auth
        targetSdk = 33
        versionCode = flutter.versionCode()            // ← Removed parentheses
        versionName = flutter.versionName ()           // ← Removed parentheses
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11

        // ⬇️ Activer la désucrification des bibliothèques Java 8
        isCoreLibraryDesugaringEnabled = true        // ↑ Nécessaire pour flutter_local_notifications
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
            isMinifyEnabled = false    // ← désactive R8
            isShrinkResources = false  // ← désactive le shrinking de ressources
            // proguardFiles(...)
        }
    }
}

// Déclaration de la dépendance de désucrification
dependencies {
    implementation(platform("com.google.firebase:firebase-bom:33.13.0"))

    // Désucrification pour prendre en charge les API Java 8 dans les dépendances AAR
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")  // ↑ Version ≥2.1.4 requise
}

flutter {
    source = "../.."
}