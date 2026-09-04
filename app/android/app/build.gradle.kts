plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "edu.ssgmce.spnf_assistant"
    // Pinned to 36 because flutter_tts compiles against it. Android SDKs are
    // backward compatible, so raising this is safe; leaving it at Flutter's
    // default fails the build outright.
    compileSdk = 36
    // Pinned rather than flutter.ndkVersion: some plugins (shared_preferences
    // among them) request a newer NDK than Flutter's default, and the mismatch
    // surfaces as a confusing link-time failure rather than a clear message.
    ndkVersion = "27.0.12077973"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "edu.ssgmce.spnf_assistant"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        // Raised from Flutter's default 21 because flutter_tts requires 24.
        //
        // This drops Android 5.0/5.1 devices, which matters given N-01's
        // "low-end Android" target. Judged worth it: API 24 is Android 7.0
        // (2016), those devices are now roughly a decade old and a very small
        // share of users, and text-to-speech is what makes the app usable at
        // all for someone who cannot read. Losing a sliver of very old
        // hardware to serve non-readers is the right side of that trade.
        //
        // Worth confirming at field visit #1: if a meaningful number of
        // farmers are on Android 5, revisit.
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}
