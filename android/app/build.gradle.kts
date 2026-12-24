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
        versionCode = 3
        versionName = "1.0.0-beta3"
    }

    buildFeatures.buildConfig = true

    buildTypes {
        debug {
            // 10.0.2.2, emülatörden bilgisayarın kendisidir. Gerçek telefonda bilgisayarın adresi verilir:
            // ./gradlew :app:installDebug -PduelUrl=ws://192.168.1.20:8080/v1/duel
            val url = providers.gradleProperty("duelUrl").getOrElse("ws://10.0.2.2:8080/v1/duel")
            buildConfigField("String", "DUEL_URL", "\"$url\"")
        }
        release {
            // Sunucu yayına girene kadar boştur; boşken düello düğmesi görünmez.
            buildConfigField("String", "DUEL_URL", "\"\"")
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
    implementation(libs.okhttp)
    testImplementation(kotlin("test-junit"))
}
