GODOT ?= godot
GDTOOLKIT_VERSION ?= 4.*
UV_BIN := $(shell uv tool dir --bin 2>/dev/null)
GD_FILES = $(shell git ls-files --cached --others --exclude-standard '*.gd' ':(exclude)addons/**')
ANDROID_APK := build/mobile-fighter-debug.apk

.PHONY: lint format format-check tests android-build poses gdtoolkit

LINE := ----------------------------------------
banner = @printf '\n+%s+\n| %-38s |\n+%s+\n' '$(LINE)' '$(1)' '$(LINE)'

gdtoolkit:
	@command -v uv >/dev/null || { echo "uv not found: https://docs.astral.sh/uv/"; exit 1; }
	@uv tool list | grep -q '^gdtoolkit ' || uv tool install 'gdtoolkit==$(GDTOOLKIT_VERSION)'

format: gdtoolkit
	$(call banner,format)
	$(UV_BIN)/gdformat $(GD_FILES)

format-check: gdtoolkit
	$(call banner,format-check)
	$(UV_BIN)/gdformat --check $(GD_FILES)

lint: format-check
	$(call banner,lint)
	$(UV_BIN)/gdlint $(GD_FILES)

tests:
	$(call banner,tests)
	$(GODOT) --headless --import
	$(GODOT) --headless -s addons/gut/gut_cmdln.gd

# Renders every stick figure pose to build/stick_figure_poses.png (needs a display)
poses:
	$(call banner,poses)
	$(GODOT) --headless --import
	$(GODOT) --path . --audio-driver Dummy -s tools/pose_gallery.gd

android-build:
	$(call banner,android-build)
	@test -f export_presets.cfg || { echo "export_presets.cfg not found"; exit 1; }
	@grep -q '^name="Android"' export_presets.cfg || { echo "No \"Android\" preset in export_presets.cfg"; exit 1; }
	@mkdir -p build
	$(GODOT) --headless --export-debug "Android" $(ANDROID_APK)
