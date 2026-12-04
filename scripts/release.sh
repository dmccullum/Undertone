#!/bin/zsh
# Releases Undertone: raises the build number and commits it, builds the app signed with
# Developer ID, then notarizes it and wraps it in a signed, notarized, stapled DMG in dist/
# (via DMKit/tools/release-app.sh, a sibling checkout). On success, tags the commit v<version>.
# The version and build number live in the Info.plist in scripts/build-app.sh.
set -euo pipefail
ROOT="${0:A:h:h}"
cd "$ROOT"
BUILD_SCRIPT=scripts/build-app.sh

if [[ -n "$(git status --porcelain)" ]]; then
    echo "The working tree has uncommitted changes; commit or stash them first." >&2
    exit 1
fi
VERSION="$(sed -nE 's|.*<key>CFBundleShortVersionString</key><string>([^<]+)</string>.*|\1|p' "$BUILD_SCRIPT")"
BUILD="$(sed -nE 's|.*<key>CFBundleVersion</key><string>([0-9]+)</string>.*|\1|p' "$BUILD_SCRIPT")"
[[ -n "$VERSION" && -n "$BUILD" ]] || { echo "Couldn't read the version from $BUILD_SCRIPT." >&2; exit 1; }
if git rev-parse -q --verify "refs/tags/v$VERSION" >/dev/null; then
    echo "Tag v$VERSION already exists. Raise CFBundleShortVersionString in $BUILD_SCRIPT first." >&2
    exit 1
fi

NEXT=$((BUILD + 1))
sed -i '' -E "s|(<key>CFBundleVersion</key><string>)$BUILD(</string>)|\1$NEXT\2|" "$BUILD_SCRIPT"
git commit -q -m "Build $NEXT ($VERSION)" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -- "$BUILD_SCRIPT"
echo "Build $NEXT ($VERSION)"

export SIGN_IDENTITY="${SIGN_IDENTITY:-Developer ID Application: Daniel McCullum (6RTKH54L72)}"
"$BUILD_SCRIPT"
rm -rf dist
mkdir -p dist
/usr/bin/ditto build/Undertone.app dist/Undertone.app
"$ROOT/../DMKit/tools/release-app.sh" dist/Undertone.app dist

git tag -a "v$VERSION" -m "Undertone $VERSION (build $NEXT)"
echo "Tagged v$VERSION. Not pushed."
