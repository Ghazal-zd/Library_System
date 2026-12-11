allprojects {
    repositories {
        // Allows pre-downloaded Flutter engine artifacts (ARM jars are very
        // large and time out on slow connections) to be resolved offline.
        mavenLocal()
        // Public mirror for Google's Maven repository. Used first because
        // dl.google.com is not reachable from some networks.
        maven { url = uri("https://maven.aliyun.com/repository/google") }
        google()
        mavenCentral()
    }
}

// Some Flutter plugins pin their own Android Gradle Plugin version inside
// buildscript { dependencies { classpath(...) } }. Those versions may not be
// available offline, so force every subproject to the version used by the app.
subprojects {
    buildscript {
        configurations.configureEach {
            resolutionStrategy.eachDependency {
                if (requested.group == "com.android.tools.build" && requested.name == "gradle") {
                    useVersion("9.1.0")
                }
            }
        }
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
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
