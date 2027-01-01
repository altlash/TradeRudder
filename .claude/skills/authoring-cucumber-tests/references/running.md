# Running Cucumber on Maven and Gradle

Use the wrapper (`./mvnw`, `./gradlew`) when the repository has one; without one, use `mvn` or `gradle` and note that the installed version must suit the build. Names below assume the JUnit Platform engine (`cucumber-junit-platform-engine`). Cucumber runs as part of the normal test task, so `mvn test` and `./gradlew test` include it.

## Everything
- Maven: `mvn test`
- Gradle: `./gradlew test`

## One scenario, one feature, a tag or a name
Cucumber properties are read from system properties, `junit-platform.properties` or the `@ConfigurationParameter` annotations. Keys: `cucumber.features` (path, optionally `:line`), `cucumber.filter.tags`, `cucumber.filter.name`, `cucumber.plugin`, `cucumber.glue`. The line in `path:line` is the line of the `Scenario:` keyword (or of an Examples row, to run just that row). Combine a tag and a name filter with both properties; combine a line selector with a tag only if you check the count.

**Maven** (Surefire passes `-D` options through):
- In a repository whose runner is a `@Suite` class, `-Dsurefire.includeJUnit5Engines=cucumber` makes Maven run the Cucumber engine directly and skip the suite, so that `cucumber.features` and the tag filter select what runs and nothing runs twice. If the runner is the legacy JUnit 4 style, leave that flag out.
- One scenario: `mvn test -Dsurefire.includeJUnit5Engines=cucumber -Dcucumber.features=src/test/resources/features/orders.feature:12`
- Tag: `mvn test -Dsurefire.includeJUnit5Engines=cucumber -Dcucumber.filter.tags="@smoke and not @wip"`

**Gradle** does not forward `-D` options to the test JVM by default. The build needs:

```kotlin
tasks.test {
    useJUnitPlatform()
    listOf("cucumber.features", "cucumber.filter.tags", "cucumber.filter.name", "cucumber.plugin", "cucumber.execution.dry-run")
        .forEach { key -> System.getProperty(key)?.let { systemProperty(key, it) } }
}
```

Groovy form:

```groovy
test {
    useJUnitPlatform()
    ['cucumber.features', 'cucumber.filter.tags', 'cucumber.filter.name', 'cucumber.plugin', 'cucumber.execution.dry-run'].each { key ->
        if (System.getProperty(key)) { systemProperty key, System.getProperty(key) }
    }
}
```

When running selected scenarios, also restrict Gradle to the Cucumber engine (`useJUnitPlatform { includeEngines("cucumber") }`, only for that run, or by a separate task) so a `@Suite` class does not run the whole suite as well. This is the expected behavior and has not been run here; confirm from the scenario count. Gradle skips an up-to-date test task, so repeat runs need `--rerun` (Gradle 7.6 and later) or `cleanTest`. Then `./gradlew test -Dcucumber.features=src/test/resources/features/orders.feature:12`. The `--tests` filter does not select individual scenarios. If the build does not forward these, tell the user and propose the change; do not edit the build file without a yes.

## Dry run and unused steps
- Undefined steps without running them: add `-Dcucumber.execution.dry-run=true` (same way as above). On Gradle the build must forward this key too; a build that forwards only the four filter and plugin keys silently runs the scenarios for real.
- Unused and slow steps: use the `usage` plugin, for example `-Dcucumber.plugin="usage:target/usage.txt"` (Gradle: a `build/` path).

## Reports
- JUnit XML appears in `target/surefire-reports` (Maven) or `build/test-results/test` (Gradle). Cucumber scenarios are included.
- Extra Cucumber plugins via `cucumber.plugin`, for example `pretty, html:build/reports/cucumber.html, json:build/reports/cucumber.json`.

## Legacy JUnit 4 runner
`@RunWith(Cucumber.class)` with `@CucumberOptions(features = ..., glue = ..., tags = ..., plugin = ...)`. Run with the same tasks. To run one scenario, use `-Dcucumber.features=path:line` (Cucumber reads it over the annotation) or temporarily narrow the `tags`; restore the file afterward. Follow the existing style; mention migration to the JUnit Platform as a separate task.

## New JUnit Platform setup (only when the project has none and setup is approved)
Dependencies in test scope: the Cucumber BOM, `io.cucumber:cucumber-junit-platform-engine`, `org.junit.platform:junit-platform-suite`, plus `cucumber-spring` for Spring. Suite class:

```java
import org.junit.platform.suite.api.ConfigurationParameter;
import org.junit.platform.suite.api.IncludeEngines;
import org.junit.platform.suite.api.SelectClasspathResource;
import org.junit.platform.suite.api.Suite;

import static io.cucumber.junit.platform.engine.Constants.GLUE_PROPERTY_NAME;

@Suite
@IncludeEngines("cucumber")
@SelectClasspathResource("features")
@ConfigurationParameter(key = GLUE_PROPERTY_NAME, value = "com.acme.steps")
public class RunCucumberTest {}
```

Do not add these yourself if the skill is only authoring; the project setup step owns it.

## Reading the result
A run with zero scenarios executed is a failure of setup (wrong engine, glue, path or tag), not a pass. Check the scenario count in the output. If you cannot run anything, say so and give the commands instead of results.
