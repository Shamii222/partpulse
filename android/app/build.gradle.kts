plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.partpulse"
    compileSdk = flutter.compileSdkVersion
    // ndkVersion removed: no plugin in this app builds native (C/C++) code,
    // so the ~1 GB Android NDK download is not needed.

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.partpulse.app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // DEMO signing key, kept in the repo on purpose so every build (laptop or
    // GitHub) has the SAME signature: new APKs install over old ones, and the
    // SHA-1 can be registered for Google sign-in. Not secret, NOT for the
    // Play Store — the real upload key is added later (see pending setup).
    signingConfigs {
        create("demo") {
            storeFile = file("partpulse-demo.jks")
            storePassword = "partpulse-demo"
            keyAlias = "partpulse-demo"
            keyPassword = "partpulse-demo"
        }
    }

    buildTypes {
        debug {
            signingConfig = signingConfigs.getByName("demo")
        }
        release {
            signingConfig = signingConfigs.getByName("demo")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
    }
}

flutter {
    source = "../.."
}
