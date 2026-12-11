#!/usr/bin/env bash
# Build Uproot for Apple silicon and Intel, sign it ad hoc and zip it for a GitHub release.
# Usage: scripts/release.sh 1.0.0
# It doesn't publish anything; upload dist/Uproot-<version>.zip yourself.
set -euo pipefail

version=${1:?usage: scripts/release.sh <version>}
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"

if command -v xcodegen >/dev/null; then
  xcodegen generate --quiet
fi

xcodebuild -project Uproot.xcodeproj -scheme Uproot -configuration Release \
  -derivedDataPath build ARCHS="arm64 x86_64" ONLY_ACTIVE_ARCH=NO \
  MARKETING_VERSION="$version" DEPLOYMENT_POSTPROCESSING=YES STRIP_INSTALLED_PRODUCT=YES \
  clean build | grep -E "error:|BUILD" || true

app=build/Build/Products/Release/Uproot.app
[ -d "$app" ] || { echo "Build failed: $app is missing" >&2; exit 1; }

# Debug info names the folders the app was built in, and so the builder's user name.
if LC_ALL=C grep -a -q -F "$HOME" "$app/Contents/MacOS/Uproot"; then echo "The app still contains $HOME" >&2; exit 1; fi

# Apple silicon needs a signature; without a Developer ID that is an ad hoc one.
# --options runtime keeps the hardened runtime, so no other program can load code into Uproot.
codesign --force --sign - --options runtime --entitlements Uproot/Uproot.entitlements "$app"
[[ $(codesign --display --verbose "$app" 2>&1) == *"flags="*runtime* ]] || { echo "Hardened runtime missing" >&2; exit 1; }

mkdir -p dist
zip="dist/Uproot-$version.zip"
rm -f "$zip"
ditto -c -k --norsrc --noextattr --keepParent "$app" "$zip"  # no ._ entries: unzip keeps the signature valid

echo "Architectures: $(lipo -archs "$app/Contents/MacOS/Uproot")"
echo "Size: $(du -sh "$app" | cut -f1)"
echo "Wrote $zip"
(cd dist && shasum -a 256 "$(basename "$zip")" | tee "$(basename "$zip").sha256")
echo "Put the checksum above in the release notes and attach $zip.sha256."
