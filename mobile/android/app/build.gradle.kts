import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing comes from android/key.properties (never committed, see docs/manual-tasks.md).
val keystoreProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}

// The --dart-define values (base64 "KEY=value", comma-separated) Android itself needs.
val dartDefines: Map<String, String> = (project.findProperty("dart-defines") as String?)
    ?.split(",")
    ?.map { String(Base64.getDecoder().decode(it)) }
    ?.associate { it.substringBefore("=") to it.substringAfter("=") }
    ?: emptyMap()

// Google's test AdMob app (INTAKE §13): the only one in dev, and the default of a production
// build made without ours (its ads stay off then, having no ad units).
val admobTestAppId = "ca-app-pub-3940256099942544~3347511713"

android {
    namespace = "com.keyzavia.app"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "com.keyzavia.app"
        minSdk = 24
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // The public key the keyboard checks the signed rights with (ADR-044); not a secret.
        manifestPlaceholders["rightsPublicKey"] = dartDefines["RIGHTS_PUBLIC_KEY"] ?: ""
    }

    flavorDimensions += "environment"
    productFlavors {
        create("dev") {
            dimension = "environment"
            applicationIdSuffix = ".dev"
            versionNameSuffix = "-dev"
            resValue("string", "app_name", "Keyzavia Dev")
            manifestPlaceholders["admobAppId"] = admobTestAppId
        }
        create("prod") {
            dimension = "environment"
            resValue("string", "app_name", "Keyzavia")
            manifestPlaceholders["admobAppId"] = dartDefines["ADMOB_APP_ID"] ?: admobTestAppId
        }
    }

    signingConfigs {
        if (keystoreProperties.isNotEmpty()) {
            create("release") {
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Without key.properties (local work), release builds fall back to the debug key;
            // such a build cannot be uploaded to Google Play.
            signingConfig = signingConfigs.findByName("release") ?: signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    implementation(project(":keyboard"))
    // Background check of the news (ADR-056).
    implementation("androidx.work:work-runtime-ktx:2.10.0")
}
