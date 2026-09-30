plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.firebase.crashlytics")
    // END: FlutterFire Configuration
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.bonde"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // flutter_local_notifications requires core library desugaring.
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        applicationId = "com.bonde"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Required for BuildConfig to be generated, so per-flavor values can be
    // exposed to Dart through a MethodChannel.
    buildFeatures {
        buildConfig = true
    }

    flavorDimensions += "environment"

    productFlavors {
        create("dev") {
            dimension = "environment"
            applicationIdSuffix = ".dev"
            versionNameSuffix = "-dev"
            // 10.0.2.2 is the host machine as seen from the Android emulator.
            // `localhost` there is the emulator's own loopback, which is why
            // the app could never reach the API on Android.
            buildConfigField("String", "API_URL", "\"http://10.0.2.2:3001/api\"")
            buildConfigField("String", "APP_FLAVOR_NAME", "\"dev\"")
        }
        create("stage") {
            dimension = "environment"
            applicationIdSuffix = ".stage"
            versionNameSuffix = "-stage"
            buildConfigField("String", "API_URL", "\"https://api.stage.bonde.app/api\"")
            buildConfigField("String", "APP_FLAVOR_NAME", "\"stage\"")
        }
        create("prod") {
            dimension = "environment"
            // No suffix — production uses the base applicationId.
            buildConfigField("String", "API_URL", "\"https://api.bonde.app/api\"")
            buildConfigField("String", "APP_FLAVOR_NAME", "\"prod\"")
        }
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
