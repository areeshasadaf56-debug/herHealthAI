import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The app's own signing key: android/key.properties points at the keystore
// (see docs/RELEASE_SIGNING.md). Neither file is ever committed.
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
}

// What stops a release from being signed with the app's own key, or null.
val signingProblem: String? = run {
    if (!keystorePropertiesFile.exists()) return@run "android/key.properties does not exist."
    val missing = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
        .filter { keystoreProperties.getProperty(it).isNullOrBlank() }
    if (missing.isNotEmpty()) {
        return@run "android/key.properties has no value for: ${missing.joinToString()}."
    }
    val store = file(keystoreProperties.getProperty("storeFile"))
    if (!store.isFile) "the keystore file was not found: $store" else null
}

// Test builds only (the "Phone builds" workflow): sign with the debug key.
val allowDebugSigning = System.getenv("ALLOW_DEBUG_SIGNING") == "true"

// Never fall back to the debug key quietly: such an app can't go on the
// Play Store and can't update a properly signed install. Checked only when
// a release is really being built, so debug builds need no key.
gradle.taskGraph.whenReady {
    val buildsRelease = allTasks.any {
        it.project == project && it.name in setOf("packageRelease", "packageReleaseBundle", "signReleaseBundle")
    }
    if (buildsRelease && signingProblem != null && !allowDebugSigning) {
        throw GradleException(
            "This release can't be signed with your own key: $signingProblem\n" +
                "Follow docs/RELEASE_SIGNING.md. To try the app on your own phone, " +
                "use a debug build instead: flutter run"
        )
    }
}

android {
    namespace = "com.areesha.wellnesssaheli"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = "28.2.13676358"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // Required by flutter_local_notifications (scheduled reminders).
        isCoreLibraryDesugaringEnabled = true
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // Unique Application ID -- not com.example.*, Google Play rejects that.
        applicationId = "com.areesha.wellnesssaheli"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            if (signingProblem == null) {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            // Without a usable key the check above stops the build, unless
            // it is a test build.
            signingConfig = signingConfigs.getByName(
                if (signingProblem != null && allowDebugSigning) "debug" else "release"
            )
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    // Required by flutter_local_notifications (scheduled reminders).
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    // Theme.AppCompat for the launch theme (see res/values/styles.xml).
    implementation("androidx.appcompat:appcompat:1.7.0")
}
