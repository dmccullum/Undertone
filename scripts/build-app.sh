#!/bin/zsh
set -eu
cd "$(dirname "$0")/.."
BUNDLE_ID="com.danielmccullum.Undertone"

# Shortcuts only finds App Intents through Metadata.appintents, which Xcode makes from the
# compile-time values the compiler records for these protocols. SwiftPM doesn't, so ask the
# compiler for them here (the same list Xcode uses) and run Xcode's extractor below, as
# Granular and Glamshot do. Release builds are whole-module, so each module writes one file;
# the intents live in the Undertone module, which compiles after UndertoneKit.
INTENTS_DIR="$PWD/.build/appintents"
CONST_VALUES="$INTENTS_DIR/Undertone.swiftconstvalues"
mkdir -p "$INTENTS_DIR"
print -r -- '["AppIntent","EntityQuery","AppEntity","TransientEntity","AppEnum","AppShortcutProviding","AppShortcutsProvider","AnyResolverProviding","AppIntentsPackage","DynamicOptionsProvider","_IntentValueRepresentable","_AssistantIntentsProvider","_GenerativeFunctionExtractable"]' \
    > "$INTENTS_DIR/protocols.json"
build_release() {
    swift build -c release --disable-sandbox \
        -Xswiftc -emit-const-values-path -Xswiftc "$CONST_VALUES" \
        -Xswiftc -Xfrontend -Xswiftc -const-gather-protocols-file \
        -Xswiftc -Xfrontend -Xswiftc "$INTENTS_DIR/protocols.json"
}
build_release
# When UndertoneKit is recompiled and Undertone isn't, the file is left holding UndertoneKit's
# values, which name no intents. Compile Undertone again so it writes its own.
if ! grep -q '"Undertone\.' "$CONST_VALUES" 2>/dev/null; then
    touch Sources/Undertone/AppIntents.swift
    build_release
fi

APP="$PWD/build/Undertone.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/release/Undertone "$APP/Contents/MacOS/Undertone"

print -rl -- "$PWD"/Sources/Undertone/*.swift > "$INTENTS_DIR/sources.txt"
print -r -- "$CONST_VALUES" > "$INTENTS_DIR/constvalues.txt"
xcrun appintentsmetadataprocessor \
    --toolchain-dir "$(xcode-select -p)/Toolchains/XcodeDefault.xctoolchain" \
    --module-name Undertone \
    --sdk-root "$(xcrun --sdk macosx --show-sdk-path)" \
    --xcode-version "$(xcodebuild -version | awk '/Build version/ { print $3 }')" \
    --platform-family macOS \
    --deployment-target 26.0 \
    --bundle-identifier "$BUNDLE_ID" \
    --target-triple "$(uname -m)-apple-macos26.0" \
    --binary-file "$APP/Contents/MacOS/Undertone" \
    --source-file-list "$INTENTS_DIR/sources.txt" \
    --swift-const-vals-list "$INTENTS_DIR/constvalues.txt" \
    --output "$APP/Contents/Resources" \
    --compile-time-extraction \
    --deployment-aware-processing \
    --no-app-shortcuts-localization >/dev/null
if [[ ! -f "$APP/Contents/Resources/Metadata.appintents/extract.actionsdata" ]]; then
    echo "App Intents metadata wasn’t generated; Shortcuts won’t see Undertone’s actions." >&2
    exit 70
fi

# SwiftPM stamps the binary's SDK version with the deployment target (26.0), so AppKit treats the
# app as built against the 26 SDK and withholds behavior that newer SDKs opt into. Record the real
# SDK instead; the minimum OS stays 26.0.
vtool -set-build-version macos 26.0 "$(xcrun --sdk macosx --show-sdk-version)" -replace \
    -output "$APP/Contents/MacOS/Undertone" "$APP/Contents/MacOS/Undertone"

# Compile the Icon Composer icon (Icon/Undertone.icon) and the asset catalog (the AccentColor
# colorset) into one Assets.car, plus Undertone.icns.
# The paths must be absolute: actool's icon exporter fails on a relative one and writes nothing.
# Assets.car carries the Liquid Glass icon (CFBundleIconName); the .icns backs CFBundleIconFile.
xcrun actool "$PWD/Icon/Undertone.icon" "$PWD/Resources/Assets.xcassets" \
    --compile "$APP/Contents/Resources" \
    --app-icon "Undertone" \
    --accent-color "AccentColor" \
    --output-partial-info-plist "$PWD/build/icon-partial.plist" \
    --platform macosx --minimum-deployment-target 26.0 \
    --errors --warnings >/dev/null

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>Undertone</string>
<key>CFBundleDisplayName</key><string>Undertone</string>
<key>CFBundleIdentifier</key><string>com.danielmccullum.Undertone</string>
<key>CFBundleExecutable</key><string>Undertone</string>
<key>CFBundleIconFile</key><string>Undertone</string>
<key>CFBundleIconName</key><string>Undertone</string>
<key>NSAccentColorName</key><string>AccentColor</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.0.1</string>
<key>CFBundleVersion</key><string>7</string>
<key>LSMinimumSystemVersion</key><string>26.0</string>
<key>LSApplicationCategoryType</key><string>public.app-category.graphics-design</string>
<key>NSHumanReadableCopyright</key><string>Copyright © 2026 Daniel McCullum. Licensed under GPL-3.0.</string>
<key>NSHighResolutionCapable</key><true/>
<key>UTExportedTypeDeclarations</key><array><dict>
<key>UTTypeIdentifier</key><string>com.danielmccullum.Undertone.recipe</string>
<key>UTTypeDescription</key><string>Undertone Recipe</string>
<key>UTTypeConformsTo</key><array><string>public.json</string></array>
<key>UTTypeIconFile</key><string>Undertone</string>
<key>UTTypeTagSpecification</key><dict>
<key>public.filename-extension</key><array><string>undertone</string></array>
</dict>
</dict></array>
<key>CFBundleDocumentTypes</key><array><dict>
<key>CFBundleTypeName</key><string>Undertone Recipe</string>
<key>CFBundleTypeRole</key><string>Viewer</string>
<key>LSHandlerRank</key><string>Owner</string>
<key>CFBundleTypeIconFile</key><string>Undertone</string>
<key>LSItemContentTypes</key><array><string>com.danielmccullum.Undertone.recipe</string></array>
</dict></array>
<key>SUFeedURL</key><string>https://apps.danielm.cc/undertone/appcast.xml</string>
<key>SUPublicEDKey</key><string>mDS+2N2Uy9im/721sIJ8aPTsTdQ5QmMxefi8pzZjaT4=</string>
<key>SUEnableAutomaticChecks</key><true/>
<key>SUScheduledCheckInterval</key><integer>86400</integer>
<key>SUAllowsAutomaticUpdates</key><true/>
<key>SUAutomaticallyUpdate</key><false/>
</dict></plist>
PLIST
# Local builds are ad hoc signed. For a release, set SIGN_IDENTITY (scripts/release.sh does) to sign
# with the hardened runtime and a secure timestamp, nested code first, then the app. No --deep.
SIGN_IDENTITY="${SIGN_IDENTITY:--}"
if [[ "$SIGN_IDENTITY" == "-" ]]; then
    ../DMKit/tools/embed-sparkle.sh "$APP" .build/release -
    codesign --force --sign - "$APP"
else
    SIGN_ARGS=(--force --sign "$SIGN_IDENTITY" --options runtime --timestamp)
    ENTITLEMENTS=(Resources/Undertone.entitlements(N))
    # Nested bundles and loose Mach-O files, deepest paths first.
    for nested in ${(On)${(f)"$(find "$APP/Contents" -mindepth 1 \
            \( -name '*.framework' -o -name '*.xpc' -o -name '*.appex' -o -name '*.app' -o -name '*.dylib' \
               -o \( -type f -perm -u+x ! -path "$APP/Contents/MacOS/Undertone" \) \) -prune -print)"}}; do
        [[ -d "$nested" ]] || file -b "$nested" | grep -q Mach-O || continue
        codesign "${SIGN_ARGS[@]}" "$nested"
    done
    # Sparkle goes in after the loop above, which would re-sign its XPC services without their entitlements.
    ../DMKit/tools/embed-sparkle.sh "$APP" .build/release "$SIGN_IDENTITY"
    codesign "${SIGN_ARGS[@]}" ${ENTITLEMENTS:+--entitlements "$ENTITLEMENTS[1]"} "$APP"
    codesign --verify --strict --verbose=2 "$APP"
fi
echo "$APP"
