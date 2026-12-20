# Define a directory for dependencies in the user's home folder
DEPS_DIR := $(HOME)/VoiceInk-Dependencies
FRAMEWORK_PATH := $(DEPS_DIR)/whisper.cpp/build-apple/whisper.xcframework
LOCAL_DERIVED_DATA := $(CURDIR)/.local-build
LOCAL_CODESIGN_IDENTITY ?=
RUN_APP_NAME ?= VoiceInk
LOCAL_APP := $(LOCAL_DERIVED_DATA)/Build/Products/Release/VoiceInk.app
PACKAGE_DIR := $(LOCAL_DERIVED_DATA)/package
PACKAGE_NAME := VoiceInk-macOS-arm64.zip

.PHONY: all clean whisper setup build local local-release local-package check healthcheck help dev run release release-setup

# Default target
all: check build

# Development workflow
dev: RUN_APP_NAME = VoiceInk Dev
dev: build run

# Prerequisites
check:
	@echo "Checking prerequisites..."
	@command -v git >/dev/null 2>&1 || { echo "git is not installed"; exit 1; }
	@command -v xcodebuild >/dev/null 2>&1 || { echo "xcodebuild is not installed (need Xcode)"; exit 1; }
	@command -v swift >/dev/null 2>&1 || { echo "swift is not installed"; exit 1; }
	@command -v xcrun >/dev/null 2>&1 || { echo "xcrun is not installed (need Xcode)"; exit 1; }
	@xcrun metal --version >/dev/null 2>&1 || { \
		echo "Metal compiler is unavailable (required by mlx-swift)."; \
		echo "Install it with: xcodebuild -downloadComponent MetalToolchain"; \
		exit 1; \
	}
	@echo "Prerequisites OK"

healthcheck: check

# Build process
whisper:
	@mkdir -p "$(DEPS_DIR)"
	@/usr/bin/lockf -k "$(DEPS_DIR)/whisper.lock" /bin/bash scripts/build-whisper.sh "$(FRAMEWORK_PATH)"

setup: whisper
	@echo "Whisper framework is ready at $(FRAMEWORK_PATH)"

build: setup
	xcodebuild -project VoiceInk.xcodeproj -scheme VoiceInk -configuration Debug CODE_SIGN_IDENTITY="" \
		-skipPackagePluginValidation \
		-skipMacroValidation \
		build

# Build locally with stable Apple Development signing when available.
local: check
	@mkdir -p "$(LOCAL_DERIVED_DATA)"
	@/usr/bin/lockf -k -t 0 "$(LOCAL_DERIVED_DATA)/local.lock" $(MAKE) _local

# Keep setup, SwiftPM resolution and the copy to Downloads under one lock.
.PHONY: _local
_local: setup
	@echo "Building VoiceInk for local use (no Apple Developer certificate required)..."
	@SIGNING_IDENTITY="$(LOCAL_CODESIGN_IDENTITY)"; \
	if [ -z "$$SIGNING_IDENTITY" ]; then \
		SIGNING_IDENTITIES=$$(security find-identity -v -p codesigning 2>/dev/null | awk '/"Apple Development: / { print $$2 }'); \
		SIGNING_IDENTITY_COUNT=$$(printf '%s\n' "$$SIGNING_IDENTITIES" | awk 'NF { count++ } END { print count + 0 }'); \
		if [ "$$SIGNING_IDENTITY_COUNT" -eq 1 ]; then \
			SIGNING_IDENTITY=$$(printf '%s\n' "$$SIGNING_IDENTITIES" | awk 'NF { print; exit }'); \
		elif [ "$$SIGNING_IDENTITY_COUNT" -gt 1 ]; then \
			echo "Multiple Apple Development identities found; set LOCAL_CODESIGN_IDENTITY to choose one; using ad-hoc signing"; \
		fi; \
	fi; \
	if [ -n "$$SIGNING_IDENTITY" ] && [ "$$SIGNING_IDENTITY" != "-" ]; then \
		SIGNING_REQUIRED=YES; \
		echo "Using stable local signing identity: $$SIGNING_IDENTITY"; \
	else \
		SIGNING_IDENTITY="-"; \
		SIGNING_REQUIRED=NO; \
		echo "Using ad-hoc signing (permissions may need approval after rebuilds)"; \
	fi; \
	xcodebuild -project VoiceInk.xcodeproj -scheme VoiceInk -configuration Release \
		-derivedDataPath "$(LOCAL_DERIVED_DATA)" \
		-xcconfig LocalBuild.xcconfig \
		CODE_SIGN_IDENTITY="$$SIGNING_IDENTITY" \
		CODE_SIGNING_REQUIRED="$$SIGNING_REQUIRED" \
		CODE_SIGNING_ALLOWED=YES \
		DEVELOPMENT_TEAM="" \
		CODE_SIGN_ENTITLEMENTS="$(CURDIR)/VoiceInk/VoiceInk.local.entitlements" \
		SWIFT_ACTIVE_COMPILATION_CONDITIONS='$$(inherited) LOCAL_BUILD' \
		-skipPackagePluginValidation \
		-skipMacroValidation \
		build
	@APP_PATH="$(LOCAL_DERIVED_DATA)/Build/Products/Release/VoiceInk.app" && \
	if [ -d "$$APP_PATH" ]; then \
		echo "Copying VoiceInk.app to ~/Downloads..."; \
		rm -rf "$$HOME/Downloads/VoiceInk.app"; \
		ditto "$$APP_PATH" "$$HOME/Downloads/VoiceInk.app"; \
		xattr -cr "$$HOME/Downloads/VoiceInk.app"; \
		echo ""; \
		echo "Build complete! App saved to: ~/Downloads/VoiceInk.app"; \
		echo "Run with: open ~/Downloads/VoiceInk.app"; \
		echo ""; \
		echo "Limitations of local builds:"; \
		echo "  - No iCloud dictionary sync"; \
		echo "  - No automatic updates (pull new code and rebuild to update)"; \
	else \
		echo "Error: Could not find built VoiceInk.app at $$APP_PATH"; \
		exit 1; \
	fi

# Alias kept for the fork: upstream `local` now builds the Release configuration.
local-release: local

# Zip the ad-hoc local build for a GitHub release. A certificate signature would publish its name and Team ID.
local-package:
	@test -d "$(LOCAL_APP)" || { echo "No local build at $(LOCAL_APP). Run: make local LOCAL_CODESIGN_IDENTITY=-"; exit 1; }
	@codesign --verify --deep --strict "$(LOCAL_APP)"
	@codesign -dvv "$(LOCAL_APP)" 2>&1 | grep -q '^Signature=adhoc$$' || { \
		echo "Release packages must be ad-hoc signed. Run: make local LOCAL_CODESIGN_IDENTITY=-"; \
		exit 1; \
	}
	@mkdir -p "$(PACKAGE_DIR)"
	@rm -f "$(PACKAGE_DIR)/$(PACKAGE_NAME)" "$(PACKAGE_DIR)/$(PACKAGE_NAME).sha256"
	@ditto -c -k --sequesterRsrc --keepParent "$(LOCAL_APP)" "$(PACKAGE_DIR)/$(PACKAGE_NAME)"
	@cd "$(PACKAGE_DIR)" && shasum -a 256 "$(PACKAGE_NAME)" > "$(PACKAGE_NAME).sha256"
	@echo "Package: $(PACKAGE_DIR)/$(PACKAGE_NAME)"
	@cat "$(PACKAGE_DIR)/$(PACKAGE_NAME).sha256"

# Run application
run:
	@if [ -d "$$HOME/Downloads/$(RUN_APP_NAME).app" ]; then \
		echo "Opening ~/Downloads/$(RUN_APP_NAME).app..."; \
		open "$$HOME/Downloads/$(RUN_APP_NAME).app"; \
	else \
		echo "Looking for $(RUN_APP_NAME).app in DerivedData..."; \
		APP_PATH=$$(find "$$HOME/Library/Developer/Xcode/DerivedData" -name "$(RUN_APP_NAME).app" -type d | head -1) && \
		if [ -n "$$APP_PATH" ]; then \
			echo "Found app at: $$APP_PATH"; \
			open "$$APP_PATH"; \
		else \
			echo "$(RUN_APP_NAME).app not found. Build it with 'make local' or use 'make dev' for the development app."; \
			exit 1; \
		fi; \
	fi

# Build a signed, notarized DMG and matching local Sparkle Appcast.
release: whisper
	@if [ -n "$(NOTES)" ]; then \
		./scripts/release.sh --notes "$(NOTES)" $(RELEASE_ARGS); \
	else \
		./scripts/release.sh $(RELEASE_ARGS); \
	fi

# Store Apple's notarization credentials securely in Keychain.
release-setup:
	@./scripts/setup-release-notarization.sh

# Cleanup
clean:
	@mkdir -p "$(DEPS_DIR)"
	@/usr/bin/lockf -k "$(DEPS_DIR)/whisper.lock" rm -rf "$(FRAMEWORK_PATH)" "$(FRAMEWORK_PATH).revision"

# Help
help:
	@echo "Available targets:"
	@echo "  check/healthcheck  Check if required CLI tools are installed"
	@echo "  whisper            Build the pinned whisper.cpp XCFramework"
	@echo "  setup              Prepare the whisper XCFramework for Xcode"
	@echo "  build              Build the VoiceInk Xcode project"
	@echo "  local              Build locally with stable signing when available"
	@echo "    LOCAL_CODESIGN_IDENTITY=<SHA or name> overrides automatic Apple Development detection"
	@echo "  local-release      Alias for local"
	@echo "  local-package      Zip the ad-hoc local build for a GitHub release"
	@echo "  run                Launch the built VoiceInk app"
	@echo "  dev                Build and run the app (for development)"
	@echo "  release            Build DMG and Appcast using release-notes/<version>.html"
	@echo "  release-setup      Store notarization credentials in Keychain"
	@echo "  all                Run full build process (default)"
	@echo "  clean              Remove the cached whisper XCFramework"
	@echo "  help               Show this help message"
