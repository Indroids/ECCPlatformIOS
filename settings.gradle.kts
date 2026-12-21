pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        google()
        mavenCentral()
        // Public, anonymous read: no credentials or secrets are needed to build.
        maven { url = uri("https://bundle.indroids.in/releases") }
    }
}

rootProject.name = "ECCPlatformBuild"
