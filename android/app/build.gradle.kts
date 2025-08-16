plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")         // <-- use org.jetbrains.kotlin.android
    id("dev.flutter.flutter-gradle-plugin")    // must be after Android/Kotlin
}

android {
    namespace = "com.example.ispr_internship_hub"
    compileSdk = flutter.compileSdkVersion

    // If your plugins require a specific NDK (e.g., inappwebview/webview/url_launcher):
    ndkVersion = "27.0.12077973"

    defaultConfig {
        applicationId = "com.example.ispr_internship_hub"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    compileOptions {
        // AGP 8+ requires Java 17
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    kotlinOptions {
        jvmTarget = "17"
    }

    buildTypes {
        release {
            // use debug keys for now so `flutter run --release` works
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}
