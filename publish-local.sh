#!/bin/sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

BUILD_DIR=${CTLOGLIST_BUILD_DIR:-"$SCRIPT_DIR/build"}
OUTPUT_DIR=${CTLOGLIST_OUTPUT_DIR:-"/tmp/ctloglist-publish"}
TOKEN_FILE=${CTLOGLIST_CLOUDFLARE_TOKEN_FILE:-"$HOME/.config/ctloglist-gen/cloudflare-token"}
PRIVATE_KEY=${CTLOGLIST_SIGNING_KEY:-"$HOME/.config/ctloglist-gen/signing-key.pem"}
PUBLIC_KEY=${CTLOGLIST_PUBLIC_KEY:-"$SCRIPT_DIR/ctloglist-signing-key.pem"}

APPLE_URL=${CTLOGLIST_APPLE_URL:-"https://valid.apple.com/ct/log_list/current_log_list.json"}
CLOUDFLARE_URL=${CTLOGLIST_CLOUDFLARE_URL:-"https://api.cloudflare.com/client/v4/radar/ct/logs"}

require_file() {
    if [ ! -r "$1" ]; then
        echo "Required file is missing or unreadable: $1" >&2
        exit 1
    fi
}

require_file "$TOKEN_FILE"
require_file "$PRIVATE_KEY"
require_file "$PUBLIC_KEY"

echo "[1/4] Building ctloglist"
cmake -S "$SCRIPT_DIR" -B "$BUILD_DIR"
cmake --build "$BUILD_DIR"

echo "[2/4] Running tests"
ctest --test-dir "$BUILD_DIR" --output-on-failure

echo "[3/4] Downloading, cross-checking, and signing the CT log list"
"$BUILD_DIR/ctloglist" publish \
    --apple-url "$APPLE_URL" \
    --cloudflare-url "$CLOUDFLARE_URL" \
    --cloudflare-token-file "$TOKEN_FILE" \
    --signer-key "$PRIVATE_KEY" \
    --output-dir "$OUTPUT_DIR"

echo "[4/4] Verifying the resulting signature"
openssl dgst -sha256 \
    -verify "$PUBLIC_KEY" \
    -signature "$OUTPUT_DIR/log_list.sig" \
    "$OUTPUT_DIR/log_list.json"

echo
echo "Done. Generated artifacts:"
for artifact in ct_log_list.cnf log_list.json log_list.sig policy-report.json; do
    printf '  %s\n' "$OUTPUT_DIR/$artifact"
done
