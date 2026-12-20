<div align="center">
  <img src="VoiceInk/Assets.xcassets/AppIcon.appiconset/256-mac.png" width="180" height="180" />
  <h1>VoiceInk</h1>
  <p>Local macOS builds of VoiceInk · <a href="#install-a-prebuilt-build">Install a prebuilt build</a> · <a href="#build-this-fork-locally">Build this fork</a></p>

  [![License](https://img.shields.io/badge/License-GPL%20v3-blue.svg)](https://www.gnu.org/licenses/gpl-3.0)
  ![Platform](https://img.shields.io/badge/platform-macOS%2015.0%2B-brightgreen)
  [![GitHub release (latest by date)](https://img.shields.io/github/v/release/Beingpax/VoiceInk)](https://github.com/Beingpax/VoiceInk/releases)
  ![GitHub all releases](https://img.shields.io/github/downloads/Beingpax/VoiceInk/total)
  ![GitHub stars](https://img.shields.io/github/stars/Beingpax/VoiceInk?style=social)
  <p>
    <a href="https://tryvoiceink.com">Website</a> •
    <a href="https://www.youtube.com/@tryvoiceink">YouTube</a>
  </p>
</div>

---

VoiceInk transcribes speech into text on macOS. **[zerg-su/VoiceInk](https://github.com/zerg-su/VoiceInk/tree/local-build) is a modified fork of [Pax’s VoiceInk](https://github.com/Beingpax/VoiceInk)**, distributed under the [GNU GPL v3.0](LICENSE).

## Install a prebuilt build

[Releases](https://github.com/zerg-su/VoiceInk/releases) contain the `make local` build as `VoiceInk-macOS-arm64.zip`. It runs on Apple Silicon Macs with macOS 15 or later. It works without a license key or trial, and it has no automatic updates.

The app has only an ad-hoc signature and is not notarized. macOS blocks such apps when they carry the quarantine flag. The commands below remove this flag.

Quit VoiceInk first. The official app uses the same bundle ID and settings, and the commands replace `/Applications/VoiceInk.app`. Run them in fish, zsh or bash.

```fish
cd "$HOME/Downloads"
curl -fLO https://github.com/zerg-su/VoiceInk/releases/latest/download/VoiceInk-macOS-arm64.zip
curl -fLO https://github.com/zerg-su/VoiceInk/releases/latest/download/VoiceInk-macOS-arm64.zip.sha256
shasum -a 256 -c VoiceInk-macOS-arm64.zip.sha256
rm -rf /Applications/VoiceInk.app
ditto -x -k VoiceInk-macOS-arm64.zip /Applications
xattr -dr com.apple.quarantine /Applications/VoiceInk.app
open /Applications/VoiceInk.app
```

`shasum` must print `VoiceInk-macOS-arm64.zip: OK`. If it does not, do not install the file.

If you downloaded the ZIP in a browser and macOS says the app cannot be opened, run the `xattr` command above. Alternatively, open **System Settings → Privacy & Security** and click **Open Anyway** for VoiceInk. macOS 15 no longer offers **Open** in the Control-click menu for such apps.

On first launch, allow Microphone and Accessibility access. Each new build has a new ad-hoc signature, so macOS can keep an old Accessibility entry that no longer works. After an update, if text is not pasted, reset the permission and allow it again:

```fish
tccutil reset Accessibility com.prakashjoshipax.VoiceInk
```

To update, run the install commands again.

## Build this fork locally

Use the **`local-build`** branch. The fork’s default branch is `main`. The local Release build uses upstream’s `LOCAL_BUILD` mode, so you can use it without a license key or trial. Automatic updates and iCloud dictionary sync are disabled.

You need macOS 15 or later, full Xcode with Swift 6.2 or later, its Command Line Tools, Git and CMake 3.28 or later. Open Xcode once to finish setup. Install missing tools as needed (the CMake command uses Homebrew).

```fish
brew install cmake
xcodebuild -downloadComponent MetalToolchain
```

For a fresh copy in `~/VoiceInk`, run these commands.

```fish
mkdir -p "$HOME/VoiceInk"
git -C "$HOME/VoiceInk" clone --branch local-build https://github.com/zerg-su/VoiceInk.git .
cd "$HOME/VoiceInk"
make local
```

If you already have this branch checked out, run `make local` from the repository root. The first build downloads Swift packages and builds [whisper.cpp](https://github.com/ggml-org/whisper.cpp/commit/4bf733672b2871d4153158af4f621a6dd9104f4a) from a verified source archive. Subsequent builds reuse the cached framework.

The build replaces `~/Downloads/VoiceInk.app`. Quit any running copy before opening the new one.

```fish
open "$HOME/Downloads/VoiceInk.app"
```

To install it, quit VoiceInk and drag the app from Downloads to Applications. macOS may ask for microphone and Accessibility permissions again. See [BUILDING.md](BUILDING.md) for signing options and troubleshooting.

### Changes in this fork

- **2026-12-20** — Added `make local-package` and prebuilt release install instructions.
- **2026-12-14** — Updated to upstream 2.30, added a Metal compiler check, preserved the build cache and prevented overlapping local builds. Pinned whisper.cpp to `4bf73367`, added the full GPLv3 text and documented local builds.
- **2026-05-05** — Added `make local-release` and adjusted local signing. Disabled startup checks for Sparkle updates, remote announcements and the GitHub star prompt in local builds.

![VoiceInk Mac App](https://github.com/user-attachments/assets/12367379-83e7-48a6-b52c-4488a6a04bba)

## Features

- 🎙️ **Accurate Transcription**: Local AI models that transcribe your voice to text with 99% accuracy, almost instantly
- 🔒 **Privacy First**: 100% offline processing ensures your data never leaves your device
- ⚡ **Modes**: Intelligent app detection automatically applies your perfect pre-configured settings based on the app/ URL you're on
- 🧠 **Context Aware**: Smart AI that understands your screen content and adapts to the context
- 🎯 **Global Shortcuts**: Configurable keyboard or mouse shortcuts for quick recording and push-to-talk functionality
- 📝 **Personal Dictionary**: Train the AI to understand your unique terminology with custom words, industry terms, and smart text replacements
- 🔄 **Smart Modes**: Instantly switch between AI-powered modes optimized for different writing styles and contexts
- 🤖 **AI Assistant**: Built-in voice assistant mode for a quick chatGPT like conversational assistant

## Official VoiceInk download

Pax offers the official app with automatic updates and support at [tryvoiceink.com](https://tryvoiceink.com). Purchasing a license supports upstream development.

### Homebrew

Homebrew also installs the official app.

```fish
brew install --cask voiceink
```

## Documentation

- [Building from Source](BUILDING.md) - Detailed instructions for building the project
- [Contributing Guidelines](CONTRIBUTING.md) - How to contribute to VoiceInk
- [Code of Conduct](CODE_OF_CONDUCT.md) - Our community standards

## Contributing

This project is **not accepting pull requests** at this time. You're welcome to fork and modify VoiceInk for your own use.

You can still contribute by:
- Reporting bugs via [issues](https://github.com/Beingpax/VoiceInk/issues)
- Suggesting features or enhancements
- Improving documentation via issues

For more details, see our [Contributing Guidelines](CONTRIBUTING.md). For build instructions, see our [Building Guide](BUILDING.md).

## License

This project is licensed under the GNU General Public License v3.0 - see the [LICENSE](LICENSE) file for details.

## Support

If you encounter any issues or have questions, please:
1. Check the existing issues in the GitHub repository
2. Create a new issue if your problem isn't already reported
3. Provide as much detail as possible about your environment and the problem

## Acknowledgments

### Core Technology
- [whisper.cpp](https://github.com/ggerganov/whisper.cpp) - High-performance inference of OpenAI's Whisper model
- [FluidAudio](https://github.com/FluidInference/FluidAudio) - Used for Parakeet model implementation
- [TranscribeCpp for Swift](https://github.com/Beingpax/Transcribe-cpp-swift) - SwiftPM distribution of [transcribe.cpp](https://github.com/handy-computer/transcribe.cpp), used for local GGUF transcription models
- [SenseVoice Small](https://huggingface.co/FunAudioLLM/SenseVoiceSmall) by FunAudioLLM / Alibaba - Multilingual model available under the [FunASR Model Open Source License Agreement](https://github.com/modelscope/FunASR/blob/main/MODEL_LICENSE)

### Essential Dependencies
- [Sparkle](https://github.com/sparkle-project/Sparkle) - Keeping VoiceInk up to date
- [KeyboardShortcuts](https://github.com/sindresorhus/KeyboardShortcuts) - User-customizable keyboard shortcuts
- [LaunchAtLogin](https://github.com/sindresorhus/LaunchAtLogin) - Launch at login functionality
- [MediaRemoteAdapter](https://github.com/ejbills/mediaremote-adapter) - Media playback control during recording
- [Zip](https://github.com/marmelroy/Zip) - File compression and decompression utilities
- [Swift Atomics](https://github.com/apple/swift-atomics) - Low-level atomic operations for thread-safe concurrent programming


---

Made with ❤️ by Pax
