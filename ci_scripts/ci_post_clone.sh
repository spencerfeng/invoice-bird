#!/bin/zsh
set -e

# Path to repository root. Resolved from this script's own location rather
# than $CI_PRIMARY_REPOSITORY_DIR alone: Xcode Cloud invokes this script with
# its cwd set to ci_scripts/, and relying on the env var for `cd` left
# xcodegen looking for project.yml inside ci_scripts/ instead of repo root.
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$(dirname "$SCRIPT_DIR")"

# XcodeGen outputs (project, Info.plist, entitlements, scheme) are
# gitignored (see AGENTS.md), so they don't exist yet in a fresh Xcode
# Cloud clone. Generate them before anything else touches the project.
brew install xcodegen
xcodegen generate

# XcodeGen writes an explicit Info.plist whose CFBundleShortVersionString
# is $(MARKETING_VERSION), so the version the archive ships is whatever
# Configuration/Base.xcconfig holds. agvtool would patch a plist value
# Xcode never reads on its own. Set the build setting directly via xcconfig.
set_marketing_version() {
    sed -i '' "s/^MARKETING_VERSION = .*/MARKETING_VERSION = $1/" Configuration/Base.xcconfig
    # sed exits 0 even when the line is missing or spaced differently, which would ship the committed version.
    if ! grep -qx "MARKETING_VERSION = $1" Configuration/Base.xcconfig; then
        echo "Failed to write MARKETING_VERSION = $1 to Configuration/Base.xcconfig"
        exit 1
    fi
}

# Invoice Bird's version is three parts (1.0.0). A branch or tag that
# isn't fails the build here, rather than shipping 1.0.
require_three_part_version() {
    if [[ ! "$1" =~ '^[0-9]+\.[0-9]+\.[0-9]+$' ]]; then
        echo "MARKETING_VERSION must have three parts, such as 1.0.0 (got: $1)"
        exit 1
    fi
}

if [ -n "$CI_TAG" ]; then
    # Case 1: Triggered by a Tag (e.g. v1.0.0 -> 1.0.0, v1.0.0-2 -> 1.0.0)
    # A resubmission after an App Store rejection uses a new tag (e.g.
    # v1.0.0-2) rather than moving the original v1.0.0 tag, so strip any
    # "-N" resubmission suffix to keep MARKETING_VERSION unchanged.
    VERSION=${CI_TAG#v}
    VERSION=${VERSION%%-*}
    echo "► Extracting Version from Tag: $VERSION"
    require_three_part_version "$VERSION"
    set_marketing_version "$VERSION"

elif [ -n "$CI_BRANCH" ] && [[ "$CI_BRANCH" == release/* ]]; then
    # Case 2: Triggered by Release Branch (e.g. release/1.0.0 -> 1.0.0)
    VERSION=${CI_BRANCH#release/}
    echo "► Extracting Version from Branch Name: $VERSION"
    require_three_part_version "$VERSION"
    set_marketing_version "$VERSION"

else
    echo "► Not a release branch or tag. Skipping version update."
fi
