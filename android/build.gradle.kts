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
subprojects {
    afterEvaluate {
        val androidExt = project.extensions.findByName("android") ?: return@afterEvaluate

        // Fix missing namespace for old plugins
        val getNamespace = androidExt::class.java.methods.find { it.name == "getNamespace" }
        val setNamespace = androidExt::class.java.methods.find { it.name == "setNamespace" }
        if (getNamespace != null && setNamespace != null && getNamespace.invoke(androidExt) == null) {
            setNamespace.invoke(androidExt, project.group.toString())
        }

        // Force compileSdk >= 36 on all plugins (fixes isar_flutter_libs lStar error)
        val setCompileSdk = androidExt::class.java.methods.find {
            it.name == "setCompileSdk" && it.parameterCount == 1 && it.parameterTypes[0] == Int::class.java
        } ?: androidExt::class.java.methods.find {
            it.name == "setCompileSdkVersion" && it.parameterCount == 1 && it.parameterTypes[0] == Int::class.java
        }
        val getCompileSdk = androidExt::class.java.methods.find { it.name == "getCompileSdk" }
            ?: androidExt::class.java.methods.find { it.name == "getCompileSdkVersion" }
        if (setCompileSdk != null && getCompileSdk != null) {
            val current = getCompileSdk.invoke(androidExt) as? Int ?: 0
            if (current < 36) {
                setCompileSdk.invoke(androidExt, 36)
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
