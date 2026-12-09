#!/usr/bin/env bash
# Copies poker.koplugin to KOReader over its SSH server, the same way kindle-send reaches the Kindle.
#
#   KINDLE_HOST=192.168.1.50 tools/deploy.sh
#
# KINDLE_KEY (default ~/.ssh/kindle_koreader) and KINDLE_PORT (default 2222) match kindle-send.
# KINDLE_RESTART_CMD, when set, runs on the Kindle after the copy so KOReader loads the new plugin.
set -euo pipefail

HOST="${KINDLE_HOST:?set KINDLE_HOST to the IP address of the Kindle}"
KEY="${KINDLE_KEY:-$HOME/.ssh/kindle_koreader}"
PORT="${KINDLE_PORT:-2222}"
REMOTE_USER="root"
REMOTE_DIR="${KINDLE_PLUGIN_DIR:-/mnt/us/koreader/plugins/poker.koplugin}"
SOURCE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/poker.koplugin"

SSH_OPTIONS=(-i "$KEY" -p "$PORT" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null
  -o BatchMode=yes -o ConnectTimeout=8)

die() { printf 'deploy: %s\n' "$*" >&2; exit 1; }

remote() { ssh "${SSH_OPTIONS[@]}" "$REMOTE_USER@$HOST" "$@"; }

copy_with_rsync() {
  rsync -a --delete --exclude '._*' --exclude '.DS_Store' \
    -e "ssh ${SSH_OPTIONS[*]}" "$SOURCE_DIR/" "$REMOTE_USER@$HOST:$REMOTE_DIR/"
}

copy_with_tar() {
  remote "rm -rf '$REMOTE_DIR' && mkdir -p '$REMOTE_DIR'"
  COPYFILE_DISABLE=1 tar -cf - --exclude '._*' --exclude '.DS_Store' -C "$SOURCE_DIR" . \
    | remote "tar -xf - -C '$REMOTE_DIR'"
}

[[ -d $SOURCE_DIR ]] || die "missing $SOURCE_DIR"
[[ -f $KEY ]] || die "missing SSH key $KEY"
remote true || die "cannot reach KOReader SSH at $HOST:$PORT"

if remote "command -v rsync" >/dev/null 2>&1; then
  copy_with_rsync
else
  copy_with_tar
fi
printf 'deploy: copied poker.koplugin to %s:%s\n' "$HOST" "$REMOTE_DIR"

if [[ -n ${KINDLE_RESTART_CMD:-} ]]; then
  remote "$KINDLE_RESTART_CMD"
  printf 'deploy: ran the restart command\n'
else
  printf 'deploy: restart KOReader to load the plugin\n'
fi
