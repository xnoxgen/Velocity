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
    afterEvaluate {
        if (plugins.hasPlugin("com.android.library")) {
            extensions.findByName("android")?.let { ext ->
                runCatching {
                    ext.javaClass.getMethod("setCompileSdk", Int::class.javaObjectType)
                        .invoke(ext, 37)
                }.recoverCatching {
                    ext.javaClass.getMethod("setCompileSdkVersion", Int::class.javaPrimitiveType)
                        .invoke(ext, 37)
                }
            }
        }
    }
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
