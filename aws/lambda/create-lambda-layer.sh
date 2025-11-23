#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: $0 <package_name> <version>"
  echo "Example: $0 smart_open 6.3.0"
  exit 2
fi

PACKAGE="$1"
VERSION="$2"
LAYER_DIR="${PACKAGE}-${VERSION}"

# cleanup on error/exit: remove partially created layer dir unless script completed successfully
SUCCESS=0
cleanup() {
  # If SUCCESS is not set to 1, treat as failure and remove the layer directory if it exists
  if [ "${SUCCESS:-0}" -ne 1 ]; then
    if [ -n "${LAYER_DIR-}" ] && [ -d "$LAYER_DIR" ]; then
      echo "Error or interrupted: removing partially created layer directory: $LAYER_DIR" >&2
      rm -rf "$LAYER_DIR"
    fi
  fi
}
trap cleanup ERR EXIT INT TERM

# recreate layer directory
rm -rf "$LAYER_DIR"
mkdir -p "$LAYER_DIR/python"

# Install requested package and specific version into python/ for the layer
pip install "${PACKAGE}==${VERSION}" -t "$LAYER_DIR/python"

# Optional: Clean up unnecessary files to reduce size
find "$LAYER_DIR/python" -type d -name "__pycache__" -exec rm -rf {} +
find "$LAYER_DIR/python" -name "*.pyc" -delete
pushd "$LAYER_DIR" >/dev/null
zip -r "../${LAYER_DIR}.zip" python
popd >/dev/null

SUCCESS=1
rm -rf "$LAYER_DIR"
echo "Lambda layer created at: $LAYER_DIR (contains python/)"
