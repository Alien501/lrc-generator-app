import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing comes from android/key.properties (kept out of git). The release workflow writes it from
// repository secrets; locally, create it yourself. Without it, release builds fall back to the debug key.
val keystoreProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.inputStream().use(::load)
}
val hasReleaseKey = keystoreProperties.getProperty("storeFile") != null

android {
    namespace = "in.alien501.lrcgen"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "in.alien501.lrcgen"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseKey) {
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
            signingConfig = signingConfigs.getByName(if (hasReleaseKey) "release" else "debug")
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
            if (!hasReleaseKey) logger.warn("android/key.properties not found: release build is signed with the debug key.")
        }
    }
}

// Auto-sync's speech recognition is TinyASR, a Rust library in native/speech, built here for every ABI the app ships.
// Needs rustup and cargo-ndk (see native/speech/README.md). Runs only when its sources change.
val speechSource = rootProject.file("../native/speech")
val speechLibs = layout.buildDirectory.dir("speech_libs").get().asFile
val buildSpeech by tasks.registering(Exec::class) {
    inputs.dir(speechSource.resolve("src"))
    inputs.dir(speechSource.resolve("tinyasr"))
    inputs.files(
        speechSource.resolve("Cargo.toml"),
        speechSource.resolve("Cargo.lock"),
        speechSource.resolve("rust-toolchain.toml"),
        speechSource.resolve(".cargo/config.toml"),
    )
    outputs.dir(speechLibs)
    workingDir = speechSource
    val cargo = File(System.getProperty("user.home"), ".cargo/bin/cargo").takeIf { it.exists() }?.path ?: "cargo"
    commandLine(
        cargo, "ndk", "-t", "arm64-v8a", "-t", "armeabi-v7a", "-t", "x86_64",
        "-o", speechLibs.path, "build", "--release",
    )
    environment("ANDROID_NDK_HOME", android.ndkDirectory.path)
    doFirst {
        val found = runCatching { ProcessBuilder(cargo, "ndk", "--version").start().waitFor() == 0 }.getOrDefault(false)
        if (!found) throw GradleException("Building auto-sync needs rustup and cargo-ndk. See native/speech/README.md.")
    }
}
android.sourceSets.getByName("main").jniLibs.srcDir(speechLibs)
tasks.named("preBuild") { dependsOn(buildSpeech) }

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

dependencies {
    implementation("net.jthink:jaudiotagger:3.0.1")
}
