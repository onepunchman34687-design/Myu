#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GODOT_VERSION="${GODOT_VERSION:-4.7.2}"
TEMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TEMP_DIR"' EXIT

ENGINE_ZIP="$TEMP_DIR/godot.zip"
TEMPLATES_TPZ="$TEMP_DIR/templates.tpz"
ENGINE_DIR="$TEMP_DIR/engine"
TEMPLATES_DIR="$TEMP_DIR/templates"
TEMPLATE_INSTALL_DIR="$HOME/.local/share/godot/export_templates/${GODOT_VERSION}.stable"

mkdir -p "$ENGINE_DIR" "$TEMPLATES_DIR" "$TEMPLATE_INSTALL_DIR" "$PROJECT_ROOT/web"

curl --fail --location --silent --show-error \
  "https://downloads.godotengine.org/?version=${GODOT_VERSION}&flavor=stable&slug=linux.x86_64.zip&platform=linux.64" \
  --output "$ENGINE_ZIP"
curl --fail --location --silent --show-error \
  "https://downloads.godotengine.org/?version=${GODOT_VERSION}&flavor=stable&slug=export_templates.tpz&platform=templates" \
  --output "$TEMPLATES_TPZ"

unzip -q "$ENGINE_ZIP" -d "$ENGINE_DIR"
unzip -q "$TEMPLATES_TPZ" -d "$TEMPLATES_DIR"
GODOT_BIN="$(find "$ENGINE_DIR" -maxdepth 1 -type f -name 'Godot_v*_linux.x86_64' -print -quit)"
if [[ -z "$GODOT_BIN" ]]; then
  echo "Could not find the Godot editor binary in the downloaded archive." >&2
  exit 1
fi
if [[ ! -f "$TEMPLATES_DIR/templates/web_nothreads_release.zip" ]]; then
  echo "The downloaded Godot archive does not contain the Web export template." >&2
  exit 1
fi
cp "$TEMPLATES_DIR/templates/web_nothreads_release.zip" "$TEMPLATE_INSTALL_DIR/"
chmod +x "$GODOT_BIN"

"$GODOT_BIN" --headless --editor --path "$PROJECT_ROOT" --quit
"$GODOT_BIN" --headless --path "$PROJECT_ROOT" --export-release "Web" "$PROJECT_ROOT/web/index.html"
