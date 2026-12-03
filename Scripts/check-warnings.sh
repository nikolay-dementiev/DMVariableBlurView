#!/bin/bash
#
#   Scripts/check-warnings.sh <xcodebuild log> [--expect-compiled <pathspec>]...
#
# Fails when a build log holds a warning from a file of the repository, and when the log shows
# that the build compiled nothing or lost a file that --expect-compiled names. The CI workflow
# calls this path; `devkit check-warnings` of DMDevKit, which Tools/Package.swift pins, does the
# work. Arguments, standard output and the exit status pass through unchanged, and standard error
# too, but for the lines that SwiftPM prints while it fetches DMDevKit on a first run. The script
# goes to the repository root first, because devkit takes the repository from the working
# directory: a relative path argument is relative to the root, and CI runs the script from the
# root. --quiet keeps the build progress of `swift run` off standard error.
# Scripts/check-wrappers.sh checks all of this.

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT" || exit 70
exec swift run --quiet --package-path Tools devkit check-warnings "$@"
