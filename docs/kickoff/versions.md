# Versions looked up 2026-12-30 (draft input to recommendations)

Source key: npm = `npm view <pkg> version`; mvn = repo1.maven.org maven-metadata.xml; adoptium = api.adoptium.net; web = web search of official pages.

| Item | Version | Source |
|---|---|---|
| Java (latest LTS) | 25 (Temurin 25.0.5.1+2 current) | adoptium API: most_recent_lts 25; web |
| Java installed here | 8, 17.0.4.1 (active), 21 (Temurin); no 25 | [seen] /Library/Java/JavaVirtualMachines |
| Spring Boot | 4.2.1 (4.2.0 GA, 4.1.x also current) | mvn spring-boot-gradle-plugin |
| Gradle | 9.9.4 (9.9.x latest; 8.14.9 final 8.x) | web (gradle.org) |
| Boot-managed: Flyway | 12.11.0 | mvn spring-boot-dependencies 4.2.1 |
| Boot-managed: JUnit Jupiter | 6.1.3 | same |
| Boot-managed: Testcontainers | 2.0.5 (artifacts renamed testcontainers-postgresql, testcontainers-junit-jupiter) | same, mvn |
| Boot-managed: PostgreSQL driver | 42.7.15 | same |
| PostgreSQL (Docker image) | 18.7 | Docker Hub tags |
| Cucumber JVM | 8.1.0 (cucumber-java, cucumber-junit-platform-engine) | mvn |
| springdoc-openapi (webmvc ui) | 3.3.1 | mvn |
| Spotless Gradle plugin | 8.12.0 | mvn |
| JaCoCo | 0.8.16 | mvn |
| React / react-dom | 19.3.1 | npm |
| TypeScript | 7.1.2 (verify tool compatibility at execution; fall back to 6.x if a tool fails) | npm |
| Vite | 8.4.6 | npm |
| @vitejs/plugin-react | 6.4.0 | npm |
| Vitest | 5.1.2 | npm |
| @testing-library/react | 16.3.3 | npm |
| Playwright (@playwright/test) | 1.66.1 | npm |
| openapi-typescript | 7.13.0 | npm |
| msw | 3.0.13 | npm |
| Node installed | v22.17.1 (Vitest 5 wants >= 22.12) | [seen] |

Notes: Spring Boot 4.2 requires Java 17+ and supports Gradle 9; Java 25 is within the supported range per Spring docs [looked up, web]. Installing JDK 25 is a global tool install, so it is a plan item needing approval (options: Gradle toolchain auto-provisioning, or user runs `brew install --cask temurin@25`).
