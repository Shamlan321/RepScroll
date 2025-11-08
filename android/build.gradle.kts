allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val externalBuildDir = file("C:/fitscroll_build")
rootProject.layout.buildDirectory.set(externalBuildDir)

subprojects {
    project.layout.buildDirectory.set(externalBuildDir.resolve(project.name))

    val configureAndroidSdk: () -> Unit = {
        if (project.plugins.hasPlugin("com.android.application") ||
            project.plugins.hasPlugin("com.android.library")) {
            val android = project.extensions.findByName("android") as? com.android.build.gradle.BaseExtension
            android?.apply {
                compileSdkVersion(35)
            }
        }
    }

    if (!project.state.executed) {
        project.afterEvaluate {
            configureAndroidSdk()
        }
    } else {
        configureAndroidSdk()
    }
}

tasks.register<Delete>("clean") {
    delete(externalBuildDir)
}


