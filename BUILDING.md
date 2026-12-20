# Building VoiceInk

## Requirements

- macOS 15.0 or later
- Xcode with Swift 6.2 or later and Command Line Tools
- Metal Toolchain (required by mlx-swift)
- Git
- CMake 3.28 or later (`brew install cmake` with Homebrew)

Install the Metal compiler if it is not available, including after an Xcode upgrade:

```fish
xcodebuild -downloadComponent MetalToolchain
xcrun metal --version
```

## Local Build

For an existing checkout of the `local-build` branch, start at the repository root. For a fresh checkout, follow the [README](README.md#build-this-fork-locally).

```fish
make local
open ~/Downloads/VoiceInk.app
```

`make local` prepares `whisper.xcframework` in `~/VoiceInk-Dependencies`, reuses the Release build and SwiftPM checkouts in `.local-build`, and replaces `~/Downloads/VoiceInk.app`.

### Whisper dependency

[`scripts/build-whisper.sh`](scripts/build-whisper.sh) pins the full whisper.cpp commit and the SHA-256 of its source archive. The first build needs network access. The upstream script builds slices for macOS, iOS, tvOS and visionOS, so expect to see those platforms in the log.

`make whisper` reuses the framework only if its macOS binary and metadata are present and its revision matches the pin. The first run after upgrading from an unmarked cache rebuilds it. To update the pin, verify the new archive and change both values in the script. To force a rebuild, run `make clean` followed by `make whisper`.

### Local signing and build options

If another `make local` is running in the same checkout, the second command exits with a lock error. Wait for the first build to finish before retrying.

It uses `LocalBuild.xcconfig`, `VoiceInk.local.entitlements`, and the `LOCAL_BUILD` Swift flag. Without an override, it uses the only available Apple Development identity or falls back to ad-hoc signing when none or multiple are found.

Choose an identity explicitly:

```fish
make local LOCAL_CODESIGN_IDENTITY="<SHA or name>"
```

Force ad-hoc signing:

```fish
make local LOCAL_CODESIGN_IDENTITY=-
```

Local builds do not include iCloud dictionary sync or automatic updates. Ad-hoc builds may require macOS permissions again after rebuilding.

## Publish a GitHub release

Releases contain an ad-hoc build. A certificate signature would publish its name and Team ID, and without notarization it does not help on other Macs. `make local-package` refuses any other signature.

Install and authenticate the GitHub CLI once:

```fish
brew install gh
gh auth login
```

Build from a clean, pushed commit, so the release matches its source tag:

```fish
git switch local-build
git status --short
git push
make local LOCAL_CODESIGN_IDENTITY=-
make local-package
```

`git status --short` must print nothing. `make local-package` writes `VoiceInk-macOS-arm64.zip` and its `.sha256` file to `.local-build/package`. Keep these asset names: the README install commands download them from `releases/latest`.

Create the release. Change the tag and title for each release: `v<app version>-local.<n>`.

```fish
gh release create v2.30-local.1 \
    .local-build/package/VoiceInk-macOS-arm64.zip \
    .local-build/package/VoiceInk-macOS-arm64.zip.sha256 \
    --repo zerg-su/VoiceInk \
    --target (git rev-parse HEAD) \
    --latest \
    --title "VoiceInk 2.30 (local build 1)" \
    --notes "Ad-hoc signed, not notarized build of the local-build branch for Apple Silicon and macOS 15 or later. See the README for install commands."
```

## Other Commands

- `make check` — verify required tools
- `make whisper` — prepare `whisper.xcframework`
- `make build` — build the standard Debug configuration
- `make dev` — build and launch `VoiceInk Dev.app`
- `make run` — launch `~/Downloads/VoiceInk.app`, or the first app found in DerivedData
- `make local-package` — zip the ad-hoc local build for a GitHub release
- `make release` — create the signed release package
- `make release-setup` — configure release notarization credentials
- `make clean` — remove the cached whisper framework and its revision marker, preserving existing sources
- `make help` — list all commands

## Build with Xcode

```fish
make setup
open VoiceInk.xcodeproj
```

Select the `VoiceInk` scheme. Run builds `VoiceInk Dev.app`; Archive uses Release. `LOCAL_BUILD` applies only through `make local`.

## Troubleshooting

- Run `make check` to verify the required tools.
- During a fresh whisper.cpp build, CMake may print `fatal: not a git repository` while looking up version metadata. The source archive has no `.git` directory. If the build continues, the revision printed by `make whisper` identifies the source.
- If `CompileMetalFile` fails with `cannot execute tool 'metal' due to missing Metal Toolchain`, run `xcodebuild -downloadComponent MetalToolchain`, then retry `make local`.
- If a macro target such as `MLXHuggingFaceMacros` fails with `Unable to resolve Swift module dependency to a compatible module: 'SwiftCompilerPlugin'` and `SDK does not match`, the cached swift-syntax prebuilts belong to an older Xcode SDK. Run `rm -rf .local-build/SourcePackages/prebuilts`, then retry `make local`.
- Run `make whisper` if the framework is missing.
- If several Apple Development identities exist, set `LOCAL_CODESIGN_IDENTITY` explicitly.
- For additional help, open a [GitHub issue](https://github.com/Beingpax/VoiceInk/issues).
