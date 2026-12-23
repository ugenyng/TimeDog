#!/bin/bash
# Runs the unit tests with Xcode or with only the Command Line Tools.
set -euo pipefail
cd "$(dirname "$0")/.."

options=()
developer=$(xcode-select -p)
frameworks="$developer/Library/Developer/Frameworks"
if [[ "$developer" == *CommandLineTools* && -d "$frameworks/Testing.framework" ]]; then
    # The Command Line Tools have Swift Testing, but SwiftPM does not look for it there.
    # They lack the Foundation add-on module, so its automatic import is switched off.
    options=(-Xswiftc -Xfrontend -Xswiftc -disable-cross-import-overlays
             -Xswiftc -F -Xswiftc "$frameworks"
             -Xlinker -F -Xlinker "$frameworks"
             -Xlinker -rpath -Xlinker "$frameworks"
             -Xlinker -rpath -Xlinker "$developer/Library/Developer/usr/lib")
fi
swift test --disable-xctest ${options[@]+"${options[@]}"} "$@"
