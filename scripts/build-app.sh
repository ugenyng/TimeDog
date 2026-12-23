#!/bin/bash
# Builds build/TimeDog.app for this Mac. UNIVERSAL=1 builds for Apple silicon and Intel.
set -euo pipefail
cd "$(dirname "$0")/.."

archs=("$(uname -m)")
[[ "${UNIVERSAL:-0}" == 1 ]] && archs=(arm64 x86_64)

# Each architecture has its own build folder, so they can build at the same time.
jobs=()
binaries=()
for arch in "${archs[@]}"; do
    swift build -c release --product TimeDog \
        --triple "$arch-apple-macosx13.0" --scratch-path ".build/app-$arch" &
    jobs+=($!)
    binaries+=(".build/app-$arch/release/TimeDog")
done
for job in "${jobs[@]}"; do wait "$job"; done

app=build/TimeDog.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
lipo -create "${binaries[@]}" -output "$app/Contents/MacOS/TimeDog"
strip -Sx "$app/Contents/MacOS/TimeDog"
cp Resources/Info.plist "$app/Contents/"
cp -R Resources/*.lproj Resources/AppIcon.icns Resources/MenuBarIcon*.png "$app/Contents/Resources/"
# Ad hoc signature: enough to run on the Mac that built it, but not notarized by Apple.
codesign --force --sign - "$app"
echo "Built $app"
