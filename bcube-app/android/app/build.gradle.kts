import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Play upload key, from android/key.properties (gitignored, see bcube-app/README.md "Release"):
// storeFile (relative to android/), storePassword, keyAlias, keyPassword.
val uploadKey = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}
val hasUploadKey = !uploadKey.isEmpty

android {
    namespace = "at.bcube.app"
    // flutter_local_notifications 23 and androidx.core 1.19 compile against Android 37 (targetSdk stays Flutter's).
    compileSdk = maxOf(flutter.compileSdkVersion, 37)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // flutter_local_notifications schedules with java.time, desugared for older Android.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "at.bcube.app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["appName"] = "bcube"
    }

    signingConfigs {
        if (hasUploadKey) {
            create("upload") {
                storeFile = rootProject.file(uploadKey.getProperty("storeFile"))
                storePassword = uploadKey.getProperty("storePassword")
                keyAlias = uploadKey.getProperty("keyAlias")
                keyPassword = uploadKey.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        // Debug builds install next to the release app: at.bcube.app.dev, shown as "bcube dev".
        debug {
            applicationIdSuffix = ".dev"
            manifestPlaceholders["appName"] = "bcube dev"
        }
        release {
            // Without the upload key the debug key, so `flutter run --release` works on any machine;
            // a bundle for Play is refused below.
            signingConfig = signingConfigs.getByName(if (hasUploadKey) "upload" else "debug")
            // R8 shrinking and obfuscation (Flutter's default, stated explicitly).
            isMinifyEnabled = true
            isShrinkResources = true
            // Stripe SDK rules (flutter_stripe README).
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
    }
}

// An app bundle is only built for Play: it must not be signed with the debug key.
tasks.matching { it.name == "bundleRelease" }.configureEach {
    doFirst {
        if (!hasUploadKey) {
            throw GradleException("android/key.properties is missing: see bcube-app/README.md, \"Release\"")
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
