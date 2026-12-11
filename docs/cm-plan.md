# Configuration Management Plan: GoReport maintenance simulation

TMA4093 Software Maintenance and Configuration Management, Part B.

- Baseline: tag v1.0-baseline on commit d549762, the original GoReport before any
  change.
- Maintained version: tag v1.1, created only after CR-01 to CR-04 are merged,
  verified and audited.

## 1. Configuration items

- CI-01 System source code: lib/, android/, ios/, web/ and the other platform folders
- CI-02 Build and dependency files: pubspec.yaml, pubspec.lock, analysis_options.yaml,
  android/app/build.gradle.kts
- CI-03 Design documents: docs/design/ (impact map)
- CI-04 User guide: lib/help_center/help_center_screen.dart
- CI-05 Tests: test/
- CI-06 CM plan and status record: docs/cm-plan.md and docs/status.md
- CI-07 README.md and CHANGELOG.md
- CI-08 Verification and audit evidence: evidence/ (one folder per CR plus audit/)
- CI-09 Backend configuration, frozen: firebase.json, firestore.rules,
  lib/firebase_options.dart. No change is allowed; a needed change becomes a new CR.

## 2. Repository structure

README.md, CHANGELOG.md, lib/, test/, the platform folders and the backend files
stay at the root. Documents go in docs/ (docs/design/, docs/cm-plan.md,
docs/status.md). Evidence goes in evidence/CR-01/ to evidence/CR-04/ and
evidence/audit/.

## 3. Naming conventions

- CR ID: CR-01 to CR-04
- Issue title: [CR-01] Corrective: short title
- Branch: change/CR-01-short-description
- Commit message: the CR ID first, then an imperative summary of at most 72 characters
- Pull request: the title starts with the CR ID; the description includes Closes #
  followed by the Issue number
- Code label: // SIMULATED CR-01: description, as a code comment
- Version tags: v1.0-baseline and v1.1
- Evidence file: evidence/CR-01/ with the figure number first, for example
  B5.1-test-result.png
- Pull requests that change documents and are not tied to a CR use the branch prefix
  docs/ and the title prefix DOCS:

## 4. Rules

- Baseline: the unchanged GoReport is imported with its history so that commit
  d549762 keeps its ID. The annotated tag v1.0-baseline is created on that commit
  before any CR work and is never moved or deleted.
- Version control: one short-lived branch per CR from main. Small commits, each
  starting with the CR ID. No direct commits to main after the baseline. Changes are
  integrated through a pull request with a merge commit, then the branch is deleted.
- Change control: one GitHub Issue per CR with the problem, scope, artefacts,
  category and acceptance condition. The group labels it Approved before the first
  commit. The pull request closes it. A member of another CR pair reviews the diff
  and the acceptance check. Rejected or deferred CRs keep a recorded reason.
- Traceability: CR, Issue, branch, commits, pull request, merge commit, verification
  record in evidence/ and tag v1.1, listed in one table in README.md.
- Release: tag v1.1 only after all four CRs are merged, checks pass on main and the
  audit passes. CHANGELOG.md lists each CR ID and pull request.
- Configuration audit: approval before the first commit; changed files match the CR
  artefact list; naming rules; review by a non-author; verification evidence linked;
  simulated code labelled; documents and CHANGELOG updated; no new secrets committed.
- Status accounting: the states are Proposed, Approved, In progress, In review and
  Closed, plus Rejected or Deferred. Issue labels hold the current state.
  docs/status.md records state, date, owner and evidence link, and is updated
  through a pull request after each merge.