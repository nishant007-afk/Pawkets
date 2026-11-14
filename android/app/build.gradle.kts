import java.io.File
import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.habitpet.habit_pet"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // Required for flutter_local_notifications desugaring
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.habitpet.habit_pet"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        multiDexEnabled = true
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    val keystorePropertiesFile = rootProject.file("key.properties")
    val keystoreProperties = Properties()
    if (keystorePropertiesFile.exists()) {
        FileInputStream(keystorePropertiesFile).use { stream ->
            keystoreProperties.load(stream)
        }
    }

    signingConfigs {
        create("release") {
            // Prefer environment variables so passwords are never committed.
            // Fall back to key.properties for local builds (file is gitignored).
            keyAlias = System.getenv("PAWKETS_KEY_ALIAS")
                ?: keystoreProperties.getProperty("keyAlias")
            keyPassword = System.getenv("PAWKETS_KEY_PASSWORD")
                ?: keystoreProperties.getProperty("keyPassword")
            val storeFilePath = System.getenv("PAWKETS_STORE_FILE")
                ?: keystoreProperties.getProperty("storeFile")
            if (storeFilePath != null) {
                storeFile = file(storeFilePath)
            }
            storePassword = System.getenv("PAWKETS_STORE_PASSWORD")
                ?: keystoreProperties.getProperty("storePassword")
        }
    }

    buildTypes {
        release {
            val storePassFromProps = keystoreProperties.getProperty("storePassword") ?: ""
            val storePassFromEnv = System.getenv("PAWKETS_STORE_PASSWORD") ?: System.getenv("PAWKETS_KEY_PASSWORD") ?: ""
            val rawStorePassword = if (storePassFromEnv.isNotEmpty()) storePassFromEnv else storePassFromProps
            val isPlaceholderPassword = rawStorePassword.isEmpty() || rawStorePassword.startsWith("SET_VIA_ENV")
            val storeFileFromProps = keystoreProperties.getProperty("storeFile")
            val storeFileFromEnv = System.getenv("PAWKETS_STORE_FILE")
            val hasValidKeystore =
                !isPlaceholderPassword &&
                ((keystorePropertiesFile.exists() && storeFileFromProps != null) ||
                storeFileFromEnv != null)
            signingConfig = if (hasValidKeystore) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                file("proguard-rules.pro")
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
