import org.jetbrains.kotlin.gradle.plugin.mpp.apple.XCFramework

plugins {
    kotlin("multiplatform") version "2.3.21"
}

val eccVersion: String = requireNotNull(project.findProperty("ecc.version") as String?) { "Pass -Pecc.version=<platform version>, e.g. 1.0.84" }
val eccFlavor: String = requireNotNull(project.findProperty("ecc.flavor") as String?) { "Pass -Pecc.flavor=marketplace|ottito|flicks|icare" }
val platformCoordinate = "com.ind.eccsdui:ecc-platform-$eccFlavor:$eccVersion"

kotlin {
    val xcf = XCFramework("ComposeApp")

    listOf(iosArm64(), iosSimulatorArm64()).forEach { target ->
        target.binaries.framework {
            baseName = "ComposeApp"
            isStatic = true
            xcf.add(this)
            export(platformCoordinate)
        }
    }

    sourceSets {
        commonMain.dependencies {
            api(platformCoordinate)
        }
    }
}
