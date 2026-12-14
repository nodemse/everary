import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Charge android/key.properties (non versionné) pour la signature release.
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

configurations.all {
    resolutionStrategy {
        force("androidx.glance:glance-appwidget:1.2.0")
        force("androidx.compose.remote:remote-creation-android:1.0.0-alpha23")
    }
}

android {
    namespace = "nodemse.app.everary"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true

        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    defaultConfig {
        applicationId = "nodemse.app.everary"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            if (keystorePropertiesFile.exists()) {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        debug {
            // App DEBUG séparée de la release : identifiant différent => les deux s'installent côte à côte
            // (données distinctes, plus d'erreur "versionCode inférieur" en installant le debug sur la release).
            applicationIdSuffix = ".debug"
            versionNameSuffix = "-debug"
            // Même clé que la release (si key.properties existe).
            if (keystorePropertiesFile.exists()) {
                signingConfig = signingConfigs.getByName("release")
            }
        }
        release {
            // Utilise la clé release si key.properties existe, sinon la clé debug.
            signingConfig = if (keystorePropertiesFile.exists()) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
}

dependencies {
    // Desugaring pour les fonctionnalités de la librairie Java 8+ sur les anciennes versions d'Android
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
    
    // Fixed syntax: Added parentheses and double quotes
    implementation("com.google.android.gms:play-services-mlkit-barcode-scanning:18.3.1")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_11
    }
}

flutter {
    source = "../.."
}
