import com.android.build.api.dsl.LibraryExtension

private val mavenUserName = providers.gradleProperty("mavenUserName").orNull
private val mavenPassword = providers.gradleProperty("mavenPassword").orNull
val versionCode : Int = 49181
val versionName : String = "0.4.9.18.1"

plugins {
    alias(libs.plugins.android.library)
    alias(libs.plugins.dokka)
    alias(libs.plugins.dokka.javadoc)
    signing
    `maven-publish`
}

java {
    toolchain {
        languageVersion.set(JavaLanguageVersion.of(24))
        vendor.set(JvmVendorSpec.ADOPTIUM)
    }
}

group = "org.torproject"

fun getVersionNameFromGitTag(): Provider<String> = providers.exec {
    commandLine("git", "describe", "--tags", "--always")
}.standardOutput.asText.map { it.trim() }

configure<LibraryExtension> {
    namespace = "org.torproject.jni"
    compileSdk {
        version = release(37) {
            minorApiLevel = 2
        }
    }
    defaultConfig {
        minSdk = 24

        buildConfigField("int", "VERSION_CODE", versionCode.toString())
        buildConfigField("String", "VERSION_NAME", "\"${versionName}\"")

        defaultConfig {
            // This ensures the app using your library also keeps these packages
            consumerProguardFiles("consumer-rules.pro")
        }
    }

    buildTypes {
        getByName("release") {
            isMinifyEnabled = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }

    publishing {
        singleVariant("release") {
            withSourcesJar()
            withJavadocJar()
        }
    }

    buildFeatures {
        buildConfig = true
    }
}

dependencies {
    implementation(fileTree(mapOf("dir" to "libs", "include" to listOf("*.so"))))
    api(libs.androidx.localbroadcast)
}

// this is needed for reproducible builds
// by default it puts a non-deterministic footer message: Copyright 2026
// https://github.com/guardianproject/tor-android/issues/66
dokka {
    pluginsConfiguration.html {
        footerMessage.set("")
    }
}

tasks.dokkaGeneratePublicationJavadoc.configure {
    outputDirectory.set(layout.buildDirectory.dir("dokka/javadoc"))
}

afterEvaluate {
    publishing {
        publications {
            fun MavenPublication.setupPom() = pom {
                name = "tor-android"
                description = "Android Service for Embedding C Tor into your Applicaiton"
                url = "https://gitlab.torproject.org/tpo/monile/tor-android"

                licenses {
                    license {
                        name.set("The 3-Clause BSD License")
                        url.set("https://opensource.org/license/bsd-3-clause")
                    }
                }

                scm {
                    url = "https://gitlab.torproject.org/tpo/mobile/tor-android.git"
                    connection = "scm:git:git@gitlab.torproject.org:tpo/mobile/tor-android.git"
                    developerConnection = "scm:git:git@gitlab.torproject.org:tpo/mobile/tor-android.git"
                }

                developers {
                    developer {
                        id = "torproject"
                        name = "Tor Project"
                        email = "frontdesk@torproject.org"
                    }
                }
            }

            register<MavenPublication>("release") {
                groupId = "org.torproject"
                artifactId = "tor-android"
                version = versionName

                afterEvaluate {
                    from(components["release"])
                }

                setupPom()
            }



            register<MavenPublication>("snapshot") {
                groupId = "org.torproject.snapshots"
                artifactId = "tor-android"
                version = "$versionName-SNAPSHOT"

                afterEvaluate {
                    from(components["release"])
                }

                setupPom()
            }

        }
        repositories {

            maven {
                name = "centralSnapshot"
                url = uri("https://central.sonatype.com/repository/maven-snapshots/")
                credentials {
                    username = mavenUserName
                    password = mavenPassword
                }
            }

            maven {
                name = "GitLab"
                url = uri("https://gitlab.torproject.org/api/v4/projects/4029/packages/maven")
                credentials(HttpHeaderCredentials::class.java) {
                    name = mavenUserName
                    value = mavenPassword
                }
                authentication {
                    register("header", HttpHeaderAuthentication::class.java)
                }
            }

            maven {
                name = "build"
                url = uri(project.layout.buildDirectory.dir("maven"))
            }
        }
    }

    signing {
        val signingKey = when (val path = providers.gradleProperty("signingKey").orNull) {
            null -> null
            else -> File(path)
        }

        isRequired = signingKey?.exists() == true
        useInMemoryPgpKeys(
            providers.gradleProperty("signingKeyId").orNull,
            signingKey?.readText(),
            providers.gradleProperty("signingPassword").orNull
        )

        sign(publishing.publications)
    }
}
