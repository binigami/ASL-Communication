import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The release signing key. android/key.properties (never committed, see
// android/.gitignore) says where the keystore is and holds its passwords:
//   storeFile=upload-keystore.jks
//   storePassword=...
//   keyAlias=upload
//   keyPassword=...
// README.md explains how to create both. A teammate without the key still
// gets a working `flutter build apk --release`, signed with the debug key
// and with a warning, so only the person holding the key can make the build
// that is handed in or published.
val keyProperties = Properties()
val keyPropertiesFile = rootProject.file("key.properties")
val hasReleaseKey = keyPropertiesFile.exists()
if (hasReleaseKey) {
    keyProperties.load(FileInputStream(keyPropertiesFile))
}

android {
    namespace = "com.group18.asl_coms"
    // permission_handler_android 14 compiles against Android 17 (API 37), and
    // an app must compile against at least the level its plugins use. This
    // only changes which Android API the code is checked against: minSdk and
    // targetSdk below decide which phones run it and how.
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.group18.asl_coms"
        // minSdk is pinned to 24 instead of flutter.minSdkVersion, because the
        // packages of the later phases need it: flutter_webrtc and the TFLite
        // runtime behind flutter_litert both require API 24 or newer.
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                storeFile = file(keyProperties.getProperty("storeFile"))
                storePassword = keyProperties.getProperty("storePassword")
                keyAlias = keyProperties.getProperty("keyAlias")
                keyPassword = keyProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            if (hasReleaseKey) {
                signingConfig = signingConfigs.getByName("release")
            } else {
                logger.warn(
                    "ASL Coms: android/key.properties not found, so this release " +
                        "build is signed with the DEBUG key. See README.md.",
                )
                signingConfig = signingConfigs.getByName("debug")
            }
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
