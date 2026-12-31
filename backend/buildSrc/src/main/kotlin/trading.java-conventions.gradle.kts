plugins {
	java
	jacoco
	id("com.diffplug.spotless")
}

group = "dev.altlash.trading"

java {
	toolchain {
		languageVersion = JavaLanguageVersion.of(25)
	}
}

repositories {
	mavenCentral()
}

tasks.withType<Test> {
	useJUnitPlatform()
	finalizedBy(tasks.named("jacocoTestReport"))
}

jacoco {
	toolVersion = "0.8.16"
}

// Coverage is reported only; no minimum is enforced.
tasks.named<JacocoReport>("jacocoTestReport") {
	dependsOn(tasks.named("test"))
	reports {
		xml.required = true
		html.required = true
	}
}

spotless {
	java {
		target("src/**/*.java")
		googleJavaFormat("2.0.0")
	}
}
