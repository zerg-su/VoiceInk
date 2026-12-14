#!/bin/bash
set -euo pipefail

revision=4bf733672b2871d4153158af4f621a6dd9104f4a
sha256=34b91a4d18f5cc93470789b23ff86e158f987f509fba7e2a7b8622627c6c6362
framework=${1:?Expected a path to whisper.xcframework}
if [[ "$framework" != /*/whisper.xcframework ]]; then
    echo "Expected an absolute path ending in /whisper.xcframework" >&2
    exit 1
fi
stamp="$framework.revision"
binary=macos-arm64_x86_64/whisper.framework/whisper

if [[ -s "$framework/Info.plist" && -s "$framework/$binary" && -f "$stamp" && $(<"$stamp") == "$revision" ]]; then
    echo "Using cached whisper.cpp $revision"
    exit 0
fi

command -v cmake >/dev/null || { echo "Install CMake 3.28 or later (brew install cmake)." >&2; exit 1; }

# The upstream build script cleans its own build directories. Run it in
# temporary sources so an existing checkout and working framework stay intact.
work=$(mktemp -d "${TMPDIR:-/tmp}/voiceink-whisper.XXXXXXXX")
trap 'rm -rf "$work"' EXIT
cd "$work"
echo "Building whisper.cpp $revision"
curl -fsSL --retry 3 "https://codeload.github.com/ggml-org/whisper.cpp/tar.gz/$revision" -o whisper.tar.gz
echo "$sha256  whisper.tar.gz" | shasum -a 256 -c -
tar -xzf whisper.tar.gz --strip-components=1
./build-xcframework.sh

if [[ ! -s build-apple/whisper.xcframework/Info.plist || ! -s "build-apple/whisper.xcframework/$binary" ]]; then
    echo "The whisper.cpp build did not produce a macOS framework." >&2
    exit 1
fi

mkdir -p "$(dirname "$framework")"
rm -f "$stamp"
if [[ -e "$framework" ]]; then
    mv "$framework" "$work/previous.xcframework"
fi
if ! mv build-apple/whisper.xcframework "$framework"; then
    if [[ -d "$work/previous.xcframework" ]]; then
        mv "$work/previous.xcframework" "$framework"
    fi
    exit 1
fi
echo "$revision" > "$stamp"
