# Third-party notices

The agent skills and hooks under `.claude/` were copied from the AgenticDevelopment component notes (MIT licensed). Some of those notes are adapted from other MIT projects. Each skill folder that adapts upstream work carries its own `NOTICE.md` with the full license text; this file is the index.

| Source | Copyright | Used in |
|---|---|---|
| [obra/superpowers](https://github.com/obra/superpowers) | Copyright (c) 2025 Jesse Vincent | designing-before-building, writing-implementation-plans, test-first-development, executing-plans-inline, executing-plans-with-subagents, reviewing-code-changes, verifying-before-done, debugging-by-root-cause |
| [mattpocock/skills](https://github.com/mattpocock/skills) | Copyright (c) 2026 Matt Pocock | requirements-to-scenarios |
| [upstash/context7](https://github.com/upstash/context7) | Copyright (c) 2021 Upstash, Inc. | looking-up-library-docs (the idea, adapted) |

Skills without a `NOTICE.md` (spiking-and-deciding, authoring-cucumber-tests, reviewing-designs, threat-modeling-a-change, slicing-work-vertically) are original to the AgenticDevelopment notes. Hook attributions, if any, are listed below.

## Hooks
Hooks copied from the same notes carry no extra upstream notice beyond the AgenticDevelopment repository (MIT). google-java-format (Apache-2.0, Google) is downloaded by `fetch-gjf.sh`, not bundled.
