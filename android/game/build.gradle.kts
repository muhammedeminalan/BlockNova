// Oyun kuralları. Bilerek saf Kotlin'dir: bu modülde Android sınıfı kullanmak derleme hatası verir.
plugins {
    alias(libs.plugins.kotlin.jvm)
    alias(libs.plugins.kotlin.serialization)
}

kotlin {
    jvmToolchain(17)
}

dependencies {
    implementation(libs.serialization.json)
    testImplementation(kotlin("test"))
}

tasks.test {
    useJUnitPlatform()
    // iOS ve sunucuyla ortak örnekler. Dosya değişince test yeniden çalışsın diye girdi olarak yazılır.
    val contracts = rootDir.resolve("../contracts/duel/v1")
    inputs.dir(contracts)
    systemProperty("contracts", contracts.path)
}
