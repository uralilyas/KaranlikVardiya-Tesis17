#!/usr/bin/env bash
# Installs Godot 4.3 (Linux x86_64) for headless CI / cloud environments.
set -euo pipefail

GODOT_VERSION="${GODOT_VERSION:-4.3-stable}"
GODOT_BINARY="Godot_v${GODOT_VERSION}_linux.x86_64"
GODOT_URL="https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}/${GODOT_BINARY}.zip"
INSTALL_DIR="${INSTALL_DIR:-/opt/godot}"
LINK_PATH="${LINK_PATH:-/usr/local/bin/godot}"

if command -v godot >/dev/null 2>&1; then
  echo "godot already installed: $(godot --headless --version)"
  exit 0
fi

tmp="$(mktemp -d)"
trap 'rm -rf "${tmp}"' EXIT

echo "Downloading ${GODOT_URL} ..."
curl -sSL --max-time 300 -o "${tmp}/godot.zip" "${GODOT_URL}"
unzip -o -q "${tmp}/godot.zip" -d "${tmp}"

mkdir -p "${INSTALL_DIR}"
cp "${tmp}/${GODOT_BINARY}" "${INSTALL_DIR}/godot"
chmod +x "${INSTALL_DIR}/godot"
ln -sf "${INSTALL_DIR}/godot" "${LINK_PATH}"

echo "Installed: $("${LINK_PATH}" --headless --version)"
