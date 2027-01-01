# Local sources by ecosystem

All commands read what is already on disk. Run build tools offline. If a path does not exist, the source is missing: say so, do not fetch it.

## Gradle
- Version: `gradle.lockfile` if dependency locking is on; otherwise a version catalog `gradle/libs.versions.toml`; otherwise `build.gradle(.kts)`. A Spring Boot plugin version or BOM sets many versions: read the plugin line and the platform line.
- Offline resolution: `./gradlew --offline dependencies --configuration runtimeClasspath` (only works if everything is cached). It exits 0 even when a dependency cannot be resolved and marks it `FAILED` in the tree, so check the output for `FAILED`, not the exit code; for those, fall back to reading the files.
- Jars live under `~/.gradle/caches/modules-2/files-2.1/<group>/<artifact>/<version>/<hash>/`. A `-sources.jar` or `-javadoc.jar` next to the jar is the best source:
  - `unzip -l <jar> | grep <ClassName>` then `unzip -p <sources.jar> <path/ClassName.java> | sed -n '1,120p'`.
  - Without a sources jar: `javap -classpath <jar> -public <fully.qualified.ClassName>` for exact signatures (quote nested classes: `'Outer$Inner'`). This output does not show `@Deprecated`; run `javap -classpath <jar> -v <fully.qualified.ClassName> | grep -E '^  (public|protected).*\(|Deprecated: true'`; a `Deprecated: true` line belongs to the member printed above it.

## Maven
- Version: effective POM, offline: `mvn -o help:effective-pom -Doutput=/dev/stdout` or read `pom.xml` and its `<parent>` and `<dependencyManagement>` (a Spring Boot parent manages most versions).
- Tree, offline: `mvn -o dependency:tree -Dincludes=<groupId>:<artifactId>` (fails if plugins are not cached; then read the files).
- Jars live under `~/.m2/repository/<group path>/<artifact>/<version>/`. Same `unzip` and `javap` use as above.

## npm, pnpm, yarn (React and Node)
- Version: the lockfile entry for the package; `node_modules/<pkg>/package.json` `version` is what is installed.
- Read in `node_modules/<pkg>/`: `README.md`, `CHANGELOG.md` or `HISTORY.md`, `MIGRATION*.md`, the `types` or `typings` file named in `package.json` (`*.d.ts` is the exact signature and carries `@deprecated` tags), `docs/` if bundled, and the JSDoc comments in the package's own source files (for example `node_modules/lodash/debounce.js` documents every option and default).
- Many packages ship no types (React, lodash): look in `node_modules/@types/<pkg>/` instead. Its version is separate from the library's and can lag it; record both.
- `npm ls <pkg> --depth=0` is offline and shows the installed version; never run `npm install`.
- React: also check `react` and `react-dom` match, and the renderer or framework version (Next.js, React Native, Expo) that fixes behavior.

## Terraform
- Version: `.terraform.lock.hcl` (provider versions), the `required_providers` and `required_version` blocks.
- The provider schema is available only after `terraform init`, which you must not run. If `.terraform/providers` already exists, `terraform providers schema -json` reads it locally; otherwise the resource arguments are not verified from disk.
- AWS SDK for Java: the jar and sources as for Gradle and Maven; the SDK version comes from the BOM (`software.amazon.awssdk:bom`).

## Python
- Version: `poetry.lock`, `requirements*.txt`, `pip show <pkg>` (offline). Source: the package directory in `site-packages` (`pip show -f <pkg>` lists files); docstrings and `help()` for a signature; never import and run project code.

## Command line tools
- `<tool> --help`, `<tool> <command> --help`, and the man page, for the installed version.

## Reading order for a question
1. The declaration (signature, annotations, `@deprecated`).
2. The changelog entries between the project's version and the one in your memory.
3. The README or a bundled guide for usage.
4. Only then, the official site, using version-agnostic pages (current docs, full changelog, migration guide) and matching them to your version locally; never request a page by our version.
