#!/bin/bash
# Updates Soloist when needed, then runs it. Started by soloist.service.
set -u

DEVICE_NAME=$(cat "$HOME/.soloist-name" 2>/dev/null)
URL="https://soloist-builds.spotifycdn.com/soloist_release_arm64.tar.gz"
BIN="$HOME/.local/bin/soloist"
KEY_FILE="$HOME/.soloist-key"
EXPIRED=10   # Soloist's exit code when its build is too old

# Replaces the installed version only if the download is complete and unpacks.
update() {
    local tmp ok=1
    tmp=$(mktemp -d) || return 1
    echo "Downloading Soloist..."
    if curl -fsSL --retry 2 --max-time 300 -o "$tmp/soloist.tar.gz" "$URL" &&
        tar -xzf "$tmp/soloist.tar.gz" -C "$tmp" && [ -s "$tmp/soloist" ] &&
        mkdir -p "${BIN%/*}" && install -m 755 "$tmp/soloist" "$BIN.new" &&
        mv -f "$BIN.new" "$BIN"; then
        ok=0; echo "Soloist updated."
    else
        echo "Update failed. Keeping the installed version, if there is one."
    fi
    rm -rf "$tmp"
    return $ok
}

if [ ! -s "$KEY_FILE" ]; then
    echo "No API key in $KEY_FILE. Run install.sh again."
    sleep 60; exit 1
fi

tried=no
if [ ! -x "$BIN" ] || [ -n "$(find "$BIN" -mtime +6)" ]; then
    tried=yes; update
fi
if [ ! -x "$BIN" ]; then
    sleep 60; exit 1
fi

# Hand over the key through stdin, so it never shows in the process list.
"$BIN" setup-api-key < "$KEY_FILE" > /dev/null || echo "Soloist did not accept the API key."

"$BIN" --device-name "${DEVICE_NAME:-$(hostname)}" --ws 127.0.0.1:9090
code=$?

# Expired: update now, or wait 10 minutes so we don't hammer the download server.
if [ $code -eq $EXPIRED ]; then
    echo "This version of Soloist has expired."
    if [ $tried = yes ] || ! update; then sleep 600; fi
fi
exit $code
