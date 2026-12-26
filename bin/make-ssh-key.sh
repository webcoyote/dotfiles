#!/usr/bin/env bash
set -Eeuo pipefail
trap 'echo >&2 "❌ [${BASH_SOURCE[0]}:$LINENO]: $BASH_COMMAND: exit $?"' ERR

# Usage: make-ssh-key.sh [name]
# Creates the key in ~/.ssh; name defaults to ssh-keygen's default for Ed25519 keys.
# Never overwrites an existing key. Requires a passphrase.

# Work goes in main, called from the last line: bash reads a script as it runs,
# so editing this file mid-run would otherwise break it.
main() {
    SSH_DIR="$HOME/.ssh"
    NAME="${1:-id_ed25519}"

    # Accept "name" or "~/.ssh/name"; anything else with a path is rejected
    NAME="${NAME#"$SSH_DIR"/}"
    if [[ -z "$NAME" || "$NAME" == */* ]]; then
      echo "error: keys can only be created directly in $SSH_DIR" >&2
      exit 1
    fi

    KEYFILE="$SSH_DIR/$NAME"

    for f in "$KEYFILE" "$KEYFILE.pub"; do
      if [[ -e "$f" || -L "$f" ]]; then
        echo "error: $f already exists; refusing to overwrite" >&2
        exit 1
      fi
    done

    mkdir -p "$SSH_DIR"
    chmod 700 "$SSH_DIR"

    # ECDSA P-521 (ecdsa-sha2-nistp521) is the largest key size recommended by the NSA
    # but it uses random nonces and there is no way to check if bad randomness was used
    # ssh-keygen -t ecdsa -a 100 -b 521 -C pat@codeofhonor.com -f "$KEYFILE"

    # ED25519 uses deterministic nonces
    ssh-keygen -t ed25519 -a 100 -C pat@codeofhonor.com -f "$KEYFILE"

    # Reject keys with an empty passphrase: this only succeeds if the key is unencrypted
    if ssh-keygen -y -P "" -f "$KEYFILE" >/dev/null 2>&1; then
      rm -f "$KEYFILE" "$KEYFILE.pub"
      echo "error: empty passphrase not allowed; key deleted" >&2
      exit 1
    fi

    ssh-add --apple-use-keychain "$KEYFILE"
}

{ main "$@"; exit $?; }
