# Contributing to DMVariableBlurView

Thank you for helping. This guide says how to build and test the package, what a test must do, and
how to propose a change. [ENGINEERING.md](ENGINEERING.md) has the architecture and the
compatibility and release policy.

## Build and test

You need Xcode 26 or later (Swift 6.2) and an iOS simulator. CI builds and tests with Xcode 26.6,
and runs the package's tests on iOS 18.6 with Xcode 26.3 too. The library is for iOS only, so its
tests run on a simulator, with warnings as errors:

```bash
xcodebuild test -scheme DMVariableBlurView -destination 'platform=iOS Simulator,name=iPhone 17,OS=26.5' -enableCodeCoverage YES SWIFT_TREAT_WARNINGS_AS_ERRORS=YES SWIFT_SUPPRESS_WARNINGS=NO
```

Xcode compiles a dependency resolved by URL, here DMCore, with its warnings suppressed, and the
compiler refuses that beside warnings as errors. `SWIFT_SUPPRESS_WARNINGS=NO` ends the conflict, so
a warning of DMCore fails the run too.

## The checks CI runs

The checks below are scripts in `Scripts/`, and CI runs them as you do, except
`check-example-project.sh`, which needs XcodeGen, and `check-wrappers.sh`, which CI replaces by the
command it forwards to, `swift run --quiet --package-path Tools devkit check-wrappers`, so that a
fault of the script cannot turn the check into another one.

| Script | What it checks |
|---|---|
| `Scripts/lint.sh` | SwiftLint, at the version pinned in `.swiftlint.yml`. The first run fetches that version into `.build/tools` and checks its checksum, and two runs that fetch at once on one checkout do not break each other. `--analyze <xcodebuild log>` also runs the analyzer rule for unused imports. It needs the log of a clean build whose DerivedData is still on disk: a log without compiler invocations, or one whose files are gone, stops the run with status 2, and `--analyze` with no log or with one that cannot be read ends with status 1 |
| `Scripts/check-api.sh` | the public interface against `Fixtures/API/public-interface.txt`; `--self-test` runs the cases of its normalisation, which DMDevKit carries, among them the spelling of module selectors that Swift 6.4 prints (`Module::name`, read as `Module.name`), so the baseline stays as it is; `--since <ref>` prints, without a compiler, the lines the baseline lost, changed or gained since a git ref such as a release tag. A deliberate change of the public API runs it with `--update` and commits the new baseline in the same commit |
| `Scripts/check-manifest.sh` | that no manifest file (`Package.swift` and every `Package@swift-*.swift`) declares a dependency other than DMCore (at the URL that the script holds, from 1.0.0 up to the next major version), uses a plugin, declares a plugin target or declares a binary target with a url; that the installation manifest of `README.md`, with its URL pointed at a tagged copy of the tracked manifest and sources, resolves and builds for the iOS simulator and that its consumer resolves this package and DMCore only, and that the URL it names is the repository URL that the script holds, character for character, and its version that of the newest dated release heading of `CHANGELOG.md`, which `devkit check-release --latest` reads; the consumer fixture; that no resource bundle ships; and every Swift block of `README.md`, each on its own: a manifest block is evaluated, every other block compiled. A warning in a block fails it too. `--self-test` runs the readers of the manifest, of the README and of `Package.resolved` on built-in texts, with no build |
| `Scripts/check-lint-contract.sh` | that each rule in the `RULES` of `devkit.conf` fires on the lines of `Fixtures/Lint` that expect it and on no other line. It lints the fixtures in a scratch copy with the `.swiftlint.yml` of the repository, unchanged, each where its folder says: one in the root as a file of the library, one in `Domain`, `UI` or `Adapters`, or in a subfolder of one, in that folder, one under `Outside` outside the library, where it expects nothing |
| `Scripts/check-lint-tool.sh` | that the helper which fetches SwiftLint (the `swiftlint-tool.sh` of DMDevKit) does so safely when two runs overlap: the tool stays whole while another run unpacks, two first-time runs both succeed, a wrong checksum never reaches the unpack, and a failed fetch leaves nothing behind. It needs no network and no SwiftLint |
| `Scripts/check-wrappers.sh` | that the eleven scripts which `WRAPPERS` in `devkit.conf` lists forward to `devkit` faithfully (`lint`, `check-lint-contract`, `check-lint-tool`, `prepare-simulator`, `check-api`, `check-release`, `export-coverage`, `count-tests`, `check-warnings`, `launch-example` and this one): `devkit check-wrappers` copies each into a scratch repository whose path holds a space and, with a shim in place of `swift`, checks the command and the arguments that reach `devkit`, the directory, the exit status and both standard streams, that the script ends in an `exec`, that `DEVELOPER_DIR` and standard input reach `swift` as the caller had them, that the first line is `#!/bin/bash`, and that each script works from any directory. Without `WRAPPERS` it ends with status 2 |
| `Scripts/check-warnings.sh <log> [--expect-compiled <pathspec>]...` | that a build log holds no warning from a file of the repository (a file under `.build/` belongs to a dependency and does not count), that the build compiled at least one Swift file of it, and that each file the pathspecs list was compiled. CI runs it on the log of the example build, with `Examples/DMVariableBlurViewExample/*.swift`: a warning in the example or in the library fails, and so does a log that compiled nothing or lost an example source |
| `swift run --package-path Tools devkit check-cli-docs` | that the command line section of `README.md` has one copy-paste example for each command of the scripts that `WRAPPERS` in `devkit.conf` lists, none for another command, no example of a command that does not exist, and the link to the command reference of DMDevKit |
| `Scripts/coverage-gate.sh <result bundle>` | the line coverage of the library against its floor |
| `Scripts/check-release.sh <version>` | that the newest heading of `CHANGELOG.md` is that version, with a release date that is a day of the calendar and notes under it; it also takes the previous release from the tags (the highest release tag below the version that the commit reaches) and refuses a changelog whose heading below the newest does not name it, is not lower than the version or skips a reachable tag; it compares the release with it and refuses a version that keeps its major version after a removed or changed line of the interface, a breaking-changes heading in the notes (a heading of any level, or a bold line, whose first word is "breaking") or a break reported by the digester where there is one; it refuses a release whose previous release is not an ancestor of the commit, and stops with exit 2 in a shallow clone. Under GitHub Actions the reminder for added lines is also a warning annotation. `--self-test` runs these decisions on scratch repositories |
| `Scripts/export-coverage.sh <result bundle> <target> <output>` | not a check: it exports the line coverage of the library from a result bundle to LCOV, for CI to upload to Codecov; the tests of the exporter are DMDevKit's |
| `Scripts/count-tests.sh [--label <text>] <result bundle> <glob>...` | that every test method of the files the globs name ran and passed in the result bundle: a run that lost a test class or skipped a test passes the build and the coverage floor too |
| `Scripts/check-example-project.sh` | that the Xcode project of the example matches its XcodeGen spec |
| `swift run --package-path Tools devkit ci-changes --check-workflow` | not a check of the code: that every job of `ci.yml` but `changes` is in one of the two groups that `devkit.conf` names and asks for the answer of its group. CI runs it on every run, before it decides which jobs a pull request or a push to `main` needs. A pull request that changes documents only (Markdown files, the `LICENSE`, `Documentation/`, `DocumentationAndBluePrints/` and `.agents/`, outside `Sources/`, `Tests/`, `Examples/`, `Fixtures/`, `Tools/`, `Scripts/` and `.github/`, in any case of the letters), or `.coderabbit.yaml` and documents, skips the jobs `test`, `example` and `thread-sanitizer`. A push to `main` is decided the same way, from the paths the push changes. Any other path, one that no rule lists included, and any other event (a push to another branch or of a tag, a schedule, a manual run and the release) runs them all, and so does a change that cannot be listed. A pull request that changes `.coderabbit.yaml` alone, a file that no job reads, skips the job `checks` (lint, api, docs and consumer) too. To see what your branch would skip, run `swift run --package-path Tools devkit ci-changes pull_request "$(git rev-parse origin/main)" refs/pull/0/merge` on it: the base is a full commit name, as CI passes it, and the command lists the paths as CI does, both names of a renamed file included. `devkit ci-changes --classify pull_request refs/pull/0/merge` decides for a list of paths on standard input. The command is DMDevKit's, and its decisions are tried by the CI of DMDevKit |

The checks run code that the branch contains: `Package.swift`, every `Package@swift-*.swift` and the
manifest blocks of the README are evaluated by Swift Package Manager, and `project.yml` by XcodeGen.
`Tools/Package.swift` and `devkit.conf` are code of the same kind: `devkit.conf` is shell code that
runs with your rights. Before you run the checks on someone else's branch, read what that branch
changes in those files.

## The tools

`Scripts/lint.sh`, `Scripts/check-lint-contract.sh`, `Scripts/check-lint-tool.sh`,
`Scripts/prepare-simulator.sh`, `Scripts/check-api.sh`, `Scripts/check-release.sh`,
`Scripts/export-coverage.sh`, `Scripts/count-tests.sh`, `Scripts/check-warnings.sh`,
`Scripts/launch-example.sh` and `Scripts/check-wrappers.sh` are wrappers
of [DMDevKit](https://github.com/nikolay-dementiev/DMDevKit), the tooling that DMAction,
DMVariableBlurView and DMUnLoader are to share. Each goes to the repository root, which `devkit`
finds with git, so run them in a clone, and runs
`swift run --quiet --package-path Tools devkit <command>` with the arguments it was given, so the
paths that CI and this file name stay as they were. A relative path in an argument is relative to
the root. The other scripts of `Scripts/` have not moved: `check-manifest.sh`,
`check-example-project.sh` and `coverage-gate.sh`.

- `Tools/Package.swift` is a package of its own. It pins a release of DMDevKit, and
  `Tools/Package.resolved` pins its commit; Dependabot proposes the newer releases. SwiftPM reads
  only the manifest at the root of a dependency, so a package that depends on this one does not
  fetch DMDevKit.
- `devkit.conf` holds the settings of this repository that the commands read: the module and the
  library folder, the compiler flags of the interface check, the lint rules and the folder of their
  fixtures, the fact that there is no pod (`COCOAPODS`), the modules that the interface check
  compiles first (`DEPENDENCIES`, which `PREPARE` fetches), the list of the wrappers
  (`WRAPPERS`), and the two groups of CI jobs (`CI_LIGHT_JOBS` and `CI_HEAVY_JOBS`). A few
  values are also written elsewhere, and no check compares them with `devkit.conf`, so change
  both: `MODULE` in `Scripts/check-manifest.sh`, which does not read `devkit.conf`; `SWIFT_FLAGS` in
  `Package.swift`; `SOURCE_DIR` in `.swiftlint.yml`. A change to a command is a change to
  DMDevKit. The messages of a command name it as `devkit <command>`, and the script of the same
  name runs it. `ci-changes` and `check-cli-docs` have no script here.
- The first run builds `devkit`, takes several seconds and prints the lines that SwiftPM writes
  while it fetches DMDevKit; each next run adds about a second to the script. If `swift run`
  itself fails, a fetch or a build, the script ends with its status, which can be 1, the status
  that the scripts also use for findings.
- A clean checkout gets SwiftLint, at the version that `.swiftlint.yml` pins, by running
  `Scripts/lint.sh`, or alone with
  `swift run --quiet --package-path Tools devkit swiftlint-fetch 0.65.1`.
  Both need `curl`, `unzip` and `shasum`. `.swiftlint.yml` can pin only a version that DMDevKit
  has a checksum for: for another one `Scripts/lint.sh` ends with status 2 and says so, so a
  bump of SwiftLint waits for a DMDevKit release that knows the version.
- `swift run --quiet --package-path Tools devkit --help` lists the commands.

## The example app

`Examples/DMVariableBlurViewExample` uses the package from this checkout. Its rendering tests,
snapshot tests and UI tests run with:

```bash
xcodebuild test -project Examples/DMVariableBlurViewExample/DMVariableBlurViewExample.xcodeproj -scheme DMVariableBlurViewExample -destination 'platform=iOS Simulator,name=iPhone 17,OS=26.5'
```

The example shows a scene that launch arguments choose, for the UI tests and for a picture of a state:
`-uiTestScene appearance|passThrough|blocking|configured`. A name that no scene has shows a text that
names it and the known scenes; no `-uiTestScene` shows the gallery. The scene `configured` draws the blur
over stripes with `-maxBlurRadius <number>`, `-direction top|bottom|center|full`, `-centerBand <number>`
(with `center` only) and `-startOffset <number>`. An absent argument leaves the default of the library, a
value goes to the library as it is, and a value the library rejects leaves the plain blur of the system, over which the scene shows the reason as text. An
argument that cannot be read is shown with its value and draws no blur.

The snapshot references live in `Examples/DMVariableBlurViewExample/Snapshots`, one set for each
device and iOS version, named `<name>_<device>_ios<major>_<minor>.1.png`, for example
`blurredFully_iPhone17_ios26_5.1.png`. The device is the name the simulator gives the test process
in `SIMULATOR_DEVICE_NAME`, reduced to its letters and digits; a run that has none fails and does
not guess. A local run records a missing reference and fails once; CI never records one. The cell
of the `example` job that runs iPhone 17 on iOS 26.5 compares the set of that device and requires
it. A reference that another device recorded is not one of this run, even on the same iOS version.
To record a reference again, move the old file away, run the tests on that device and iOS version,
look at the new picture, and commit it with the device, the iOS version and the reason.

CI checks how many tests each cell of the `example` job ran: the `passed` and `skipped` numbers of
that cell in `.github/workflows/ci.yml` must equal the ones in the result bundle, and no test may
fail. A new test of the example changes them, and so does recording the snapshot references of a
device and iOS version that had none, since its snapshot tests were skipped and now run. Change the
numbers in the same commit.

CI checks the tests of the package in the same way in every cell of the `test` job: the step "Check
the test count" runs `Scripts/count-tests.sh` on the result bundle and `Tests/*.swift`, which counts
the test methods of `Tests` (a `func test...()` on one line, with attributes and the modifiers
`public`, `open`, `internal`, `final`, `override` and `nonisolated` allowed before `func`) and fails
unless the result bundle holds exactly that many tests passed, none failed and none skipped. A test
that you add needs no number to change, but it has to be written in a shape the pattern of
`devkit count-tests` counts: one that it does not count makes the step fail, which is how you find
out. A class that a run leaves out, and a test that skips itself, fail it; the coverage floor does
not see either. Two tests of `ReduceTransparencyTests` skip themselves when Reduce Transparency is
on, so a simulator that has it on fails the step by design. The `example` job keeps its own
numbers, above, because a cell of it skips tests by design and `count-tests` refuses any skip.

The Xcode project is generated with XcodeGen 2.45.3 from `Examples/DMVariableBlurViewExample/project.yml`,
and both are committed. Change the spec, not the project:
`Scripts/check-example-project.sh --update` regenerates the project, and
`Scripts/check-example-project.sh` checks that the two agree. Both stop when the machine has another
version of XcodeGen. CI does not install XcodeGen, so this check is yours to run before you commit a
change to the example's project.

## Tests

- XCTest, through the public API: no `@testable import`. A collaborator that a test must replace
  is declared `package`, and the test imports the module plainly.
- One `makeSUT()` factory per test class, and hand-written spies that record calls.
- Names say the subject, the condition and the expected result:
  `test_<subject>_<condition>_<expected>`.
- In a test with two or more assertions, every assertion carries a message.
- A test must be able to fail. Show it red against the code before your change, or, for a test of
  behaviour that already holds, with a temporary change of the code it covers.
- A fix starts with a test that reproduces the defect.

## Commits and pull requests

- One topic per commit, with a conventional prefix: `test:`, `fix:`, `feat:`, `refactor:`, `docs:`,
  `chore:`, `ci:` or `perf:`.
- The commit with a failing test comes before the commit that makes it pass.
- Pull requests go to `main` and are merged with a merge commit, so the test and fix pairs stay
  visible.
- A change that people using the package can notice gets an entry in `CHANGELOG.md`.
- A new private name of the system in the library is a decision for the maintainer: say so in the
  pull request, and add it to the lists in the README and in the article How the blur works.
- A review, by a person or by an automated reviewer, follows the lanes of
  [Documentation/Review/README.md](Documentation/Review/README.md).

## Releases

A release starts from a tag that is the version itself, such as `1.1.0`, on a commit of `main`:
merge first, then tag. Before the tag is pushed:

1. The newest heading of `CHANGELOG.md` is `## [<version>] -` with the release date and the notes
   under it. `Scripts/check-release.sh <version>` checks it. The installation manifest in the
   README asks for `from: "<version>"` in the same change as the heading:
   `Scripts/check-manifest.sh` compares it with the newest dated heading. The `check-release`
   example in the command line section of the README moves to the new version in the same change:
   the example fails for an older version.
2. Every breaking change, as ENGINEERING.md defines it, needs a new major version, with no
   exception for a small one. The one change that a minor version may carry is the raise of the
   iOS floor to 18 (ENGINEERING.md, "Toolchain and platforms"). A removed or changed line of the
   interface is a breaking change:
   `Scripts/check-api.sh --since <previous version>` lists them. A change of behaviour is another,
   and the notes of the release declare it in a `### Breaking changes` heading, because no script
   can see behaviour: a heading of any level, or a line in bold, in any letter case, whose first
   word is "breaking" (`#### Breaking changes (API)` counts, `### No breaking changes` does not). A
   change listed under `### Changed` alone does not count.
   `Scripts/check-release.sh` takes the previous release from the tags, not from the changelog: the
   heading below the newest one has to name the highest release tag below the version that the
   commit reaches, so a release that the changelog skips is named. A run before the tag needs the
   whole history and the tags: in a shallow clone it stops (`git fetch --unshallow --tags`). The
   script refuses a version that keeps the major version of the previous one when the baseline
   lost or changed a line, when the notes have a heading of breaking changes, or when the digester
   reports a break. Lines that were only added pass the script, with a reminder that is also a
   warning annotation in the log of the release run. A new case in a public enum is breaking and
   needs a major version; a requirement added to a protocol or an overload is additive only after
   a review that it makes no existing call ambiguous and asks nothing of a
   conformer, under the conditions of ENGINEERING.md. The script cannot classify an added line, and
   it cannot see the order of the cases of an enum or of the statements in the body of an
   inlinable function.
   It cannot tell a line that a new compiler reworded from a line that the code changed, so both
   count. Run `Scripts/check-api.sh` first, since the baseline is the interface of the library
   only while that check passes.
3. The tests of the example app pass on an iOS 18.6 simulator. CI runs the package's tests on that
   runtime, and the example app on iOS 26.5 only, so this run is local:
   `xcodebuild test -project Examples/DMVariableBlurViewExample/DMVariableBlurViewExample.xcodeproj -scheme DMVariableBlurViewExample -destination 'platform=iOS Simulator,name=iPhone 16,OS=18.6'`.
   The snapshot references of iOS 18.6 were recorded on that iPhone 16 and only this local run
   compares them: CI compares the set of the iPhone 17 on iOS 26.5. Another device records a set
   of its own on its first run and fails once.

On the tag, the release workflow runs the check, makes sure the tagged commit is on `main`, runs the
whole CI workflow, makes sure the tag still points at the commit CI tested, and drafts a GitHub
release from the changelog section. Publishing the release stays a manual step, and nothing goes to
the CocoaPods trunk.

## Security

Do not report a vulnerability in a public issue. See `SECURITY.md`.
