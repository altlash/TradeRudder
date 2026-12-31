# 0001: License deferred

Status: Open (revisit before the repository goes public)

## Context
The owner wants a license from GitHub's license picker, and also wants to forbid commercial use by others while allowing personal use. These conflict: the licenses in GitHub's picker (MIT, Apache-2.0, GPL, AGPL and similar) are open-source licenses and allow commercial use. A "no commercial use" license is source-available (for example PolyForm Noncommercial) and is not in the picker. The project brief also lists "MIT or AGPL" as an open question.

## Decision
No LICENSE file for now. Without one, the code is "all rights reserved" by default. The README says the license is undecided.

## Consequences
- Nobody else has a license to use or modify the code until one is chosen.
- Choose before making the repository public: either a picker license (accepting commercial use, AGPL being the most protective) or a noncommercial source-available license added by hand.
- A securities lawyer's view is recommended before any hosted service (see the brief).
