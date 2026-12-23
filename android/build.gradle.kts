allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
// Some plugins (e.g. agora_rtc_engine) hardcode an old compileSdk (31), but
// their AndroidX dependencies require 34+. Force a modern compileSdk on all
// Android library modules. This only affects compilation, not min/target SDK.
subprojects {
    val forceCompileSdk: Project.() -> Unit = {
        extensions.findByType(com.android.build.gradle.LibraryExtension::class.java)?.let { android ->
            val current = android.compileSdk
                ?: android.compileSdkVersion?.substringAfter("android-")?.toIntOrNull()
                ?: 0
            // Only raise outdated modules; never lower a plugin that needs newer.
            if (current < 36) android.compileSdk = 36
        }
    }
    if (state.executed) forceCompileSdk() else afterEvaluate { forceCompileSdk() }
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
