plugins {
	// Lets Gradle find or download the JDK that the build asks for (Java 25).
	id("org.gradle.toolchains.foojay-resolver-convention") version "1.0.0"
}

rootProject.name = "backend"

include("domain", "app")
