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
    project.evaluationDependsOn(":app")

    // Fix pour les plugins Flutter qui n'ont pas de namespace défini (AGP 8+)
    // + Force Java 11 pour compatibilité avec les anciens plugins
    project.pluginManager.withPlugin("com.android.library") {
        val android = project.extensions.findByType(com.android.build.gradle.LibraryExtension::class.java)
        if (android != null) {
            // Namespace fix
            if (android.namespace.isNullOrEmpty()) {
                val manifestFile = project.file("src/main/AndroidManifest.xml")
                if (manifestFile.exists()) {
                    val manifest = manifestFile.readText()
                    val packageMatch = Regex("""package\s*=\s*["']([^"']+)["']""").find(manifest)
                    packageMatch?.groupValues?.get(1)?.let { packageName ->
                        android.namespace = packageName
                    }
                }
            }
            // Force Java 11 compatibility for all library subprojects
            android.compileOptions {
                sourceCompatibility = JavaVersion.VERSION_11
                targetCompatibility = JavaVersion.VERSION_11
            }
        }
    }

    // Fix JVM target pour les plugins Flutter (desktop_drop, presentation_displays, etc.)
    // Aligne Kotlin sur JVM 11 pour correspondre à Java
    project.pluginManager.withPlugin("kotlin-android") {
        project.extensions.findByType(org.jetbrains.kotlin.gradle.dsl.KotlinAndroidProjectExtension::class.java)?.apply {
            compilerOptions {
                jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_11)
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
