import com.android.build.api.dsl.ApplicationExtension

plugins { alias(libs.plugins.android.application) }

java {
    toolchain {
        languageVersion.set(JavaLanguageVersion.of(24))
        vendor.set(JvmVendorSpec.ADOPTIUM)
    }
}

configure<ApplicationExtension> {
    namespace = "org.torproject.android.sample"
    compileSdk {
        version = release(37) {
            minorApiLevel = 2
        }
    }
    defaultConfig {
        applicationId = namespace
        minSdk = 24
        targetSdk = 38
    }

    buildFeatures {
        viewBinding = true
    }

    buildFeatures {
        viewBinding = true
    }
}

dependencies {
    implementation(libs.tor.android)
    implementation(libs.androidx.appcompat)
    implementation(libs.androidx.localbroadcast)
}
