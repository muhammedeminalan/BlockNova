plugins {
    alias(libs.plugins.android.application)
    alias(libs.plugins.kotlin.compose)
}

android {
    namespace = "com.eminalan.blocknova"
    compileSdk = 37

    defaultConfig {
        applicationId = "com.eminalan.blocknova"
        minSdk = 26
        targetSdk = 36
        versionCode = 1
        versionName = "1.0.0-beta1"
    }

    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"))
        }
    }

    // Sesler iOS ile ortaktır; kopyalanmaz. Dosyaları Tools/generate_sounds.py üretir.
    sourceSets["main"].assets.directories.add("../../BlockNova/Resources/Sounds")

    testOptions.unitTests.isReturnDefaultValues = true
}

kotlin {
    jvmToolchain(17)
}

dependencies {
    implementation(project(":game"))
    implementation(platform(libs.compose.bom))
    implementation(libs.compose.ui)
    implementation(libs.compose.foundation)
    implementation(libs.activity.compose)
    testImplementation(kotlin("test-junit"))
}
