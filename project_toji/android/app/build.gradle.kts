plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.kavya.project_toji"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.kavya.project_toji"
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
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
            isMinifyEnabled = false
            isShrinkResources = false
        }
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

// Automatically rebuild Rust native libraries when rust/ sources change (skipped if cargo is absent).
val cargoExecutable: String? = listOfNotNull(
    File(System.getProperty("user.home"), ".cargo/bin/cargo.exe").takeIf { it.exists() }?.absolutePath,
    File(System.getProperty("user.home"), ".cargo/bin/cargo").takeIf { it.exists() }?.absolutePath,
    "cargo".takeIf { cmd ->
        try {
            ProcessBuilder(cmd, "--version").start().waitFor() == 0
        } catch (_: Exception) {
            false
        }
    }
).firstOrNull()

if (cargoExecutable != null) {
    val rustDir = file("../../rust")
    val jniLibsDir = file("src/main/jniLibs")
    val abiMap = mapOf(
        "aarch64-linux-android" to "arm64-v8a",
        "armv7-linux-androideabi" to "armeabi-v7a",
        "x86_64-linux-android" to "x86_64",
    )

    val buildRustAndroid = tasks.register("buildRustAndroid") {
        group = "build"
        description = "Builds project_toji_rust shared libraries for Android ABIs into jniLibs."
        inputs.dir(File(rustDir, "src"))
        inputs.dir(File(rustDir, ".cargo"))
        inputs.file(File(rustDir, "Cargo.toml"))
        inputs.file(File(rustDir, "Cargo.lock"))
        outputs.files(abiMap.values.map { File(jniLibsDir, "$it/libproject_toji_rust.so") })

        doLast {
            abiMap.forEach { (target, abi) ->
                val proc = ProcessBuilder(
                    cargoExecutable,
                    "build",
                    "--release",
                    "--lib",
                    "--target",
                    target,
                ).directory(rustDir).inheritIO().start()
                val exit = proc.waitFor()
                if (exit != 0) {
                    throw GradleException("cargo build failed for $target with exit code $exit")
                }
                val srcSo = File(rustDir, "target/$target/release/libproject_toji_rust.so")
                val dstDir = File(jniLibsDir, abi)
                dstDir.mkdirs()
                srcSo.copyTo(File(dstDir, "libproject_toji_rust.so"), overwrite = true)
            }
        }
    }

    tasks.named("preBuild") {
        dependsOn(buildRustAndroid)
    }
}
