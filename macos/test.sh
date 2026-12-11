#!/bin/bash
# Runs test/test_plugin.gd headless in a throwaway project with the built extension.
#   GODOT=/path/to/Godot macos/test.sh
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
GODOT="${GODOT:-godot}"
PROJECT="$(mktemp -d)"
trap 'rm -rf "$PROJECT"' EXIT
mkdir -p "$PROJECT/addons"
cp -R "$HERE/addon/ios_in_app_purchase_macos" "$PROJECT/addons/"
cp "$HERE/test/test_plugin.gd" "$PROJECT/"
printf 'config_version=5\n\n[application]\n\nconfig/name="iap-macos-test"\n' > "$PROJECT/project.godot"
# The first run imports the project and writes the extension list.
"$GODOT" --headless --path "$PROJECT" --import >/dev/null 2>&1 || true
"$GODOT" --headless --path "$PROJECT" -s res://test_plugin.gd
