#!/usr/bin/env bash
set -euo pipefail

# Sync resources from Resource-Sync into local platform locations with dedup safeguards
BASE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOGFILE="$BASE_DIR/logs/sync-resources.log"
mkdir -p "$(dirname "$LOGFILE")"

secret_patterns=('refresh_token' 'client_secret' 'GOCSPX' 'sk-' 'ACCESS_TOKEN' 'AUTH_TOKEN' 'refreshToken' 'PRIVATE_KEY' '-----BEGIN PRIVATE KEY-----')

log(){ echo "[$(date -u +%Y-%m-%dT%H:%M:%SZ)] $*" | tee -a "$LOGFILE"; }

check_for_secrets(){
  local file="$1"
  # check only text files
  if ! file -b --mime-encoding "$file" 2>/dev/null | grep -qiv "binary"; then
    for p in "${secret_patterns[@]}"; do
      if grep -I --color=never -q "$p" "$file" 2>/dev/null; then
        log "SKIP secret in $file -> pattern=$p"
        return 0
      fi
    done
  fi
  return 1
}

copy_with_dedupe(){
  local src="$1" dst_dir="$2"
  mkdir -p "$dst_dir"
  local base=$(basename "$src")
  local dst="$dst_dir/$base"

  if [ -e "$dst" ]; then
    # Compare checksums for files; for directories compare tree
    if [ -f "$src" ] && [ -f "$dst" ]; then
      local ssum=$(shasum -a 256 "$src" | awk '{print $1}')
      local dsum=$(shasum -a 256 "$dst" | awk '{print $1}')
      if [ "$ssum" = "$dsum" ]; then
        log "SKIP identical $base"
        return 0
      else
        log "CONFLICT (different content) for $base in $dst_dir -> skipping to avoid duplicate"
        return 1
      fi
    elif [ -d "$src" ] && [ -d "$dst" ]; then
      # For directories, attempt to merge: copy files that don't exist, skip conflicts
      find "$src" -type f | while read -r f; do
        rel=${f#"$src"/}
        target="$dst/$rel"
        mkdir -p "$(dirname "$target")"
        if [ -e "$target" ]; then
          ssum=$(shasum -a 256 "$f" | awk '{print $1}')
          dsum=$(shasum -a 256 "$target" | awk '{print $1}')
          if [ "$ssum" = "$dsum" ]; then
            : # identical
          else
            log "CONFLICT file $rel -> skipping"
          fi
        else
          if check_for_secrets "$f"; then
            log "Not copying $f due to secret patterns"
          else
            cp -a "$f" "$target"
            log "COPIED $rel to $dst"
          fi
        fi
      done
      return 0
    else
      log "TYPE_MISMATCH for $base -> skipping"
      return 1
    fi
  else
    # dst does not exist; check for secrets, then copy
    if [ -f "$src" ]; then
      if check_for_secrets "$src"; then
        log "Not copying $src due to secret patterns"
        return 1
      fi
      cp -a "$src" "$dst"
      log "COPIED file $base to $dst_dir"
      return 0
    elif [ -d "$src" ]; then
      # copy dir excluding common secrets/keys
      rsync -a --exclude='*.key' --exclude='*.pem' --exclude='*.env' --exclude='oauth_creds.json' "$src/" "$dst/"
      log "COPIED dir $base to $dst_dir"
      return 0
    fi
  fi
}

# Mapping: source -> target
PATH_KEYS=(agents skills antigravity_plugins gemini_plugins gh_cli_ext)
PATH_VALUES=(
  "$BASE_DIR/agents|$HOME/.claude/agents"
  "$BASE_DIR/skills|$HOME/.claude/skills"
  "$BASE_DIR/plugins/.antigravity|$HOME/.antigravity"
  "$BASE_DIR/plugins/.gemini|$HOME/.gemini"
  "$BASE_DIR/gh-cli|$HOME/.local/share/gh/extensions"
)

log "Starting Resource-Sync sync"

for i in "${!PATH_KEYS[@]}"; do
  k=${PATH_KEYS[$i]}
  val=${PATH_VALUES[$i]}
  IFS='|' read -r src dst <<< "$val"
  log "Processing $k -> src=$src dst=$dst"
  if [ ! -e "$src" ]; then
    log "Source $src not found, skipping"
    continue
  fi

  # If src is a directory, iterate entries
  if [ -d "$src" ]; then
    for entry in "$src"/*; do
      [ -e "$entry" ] || continue
      # Skip obvious secrets files
      if check_for_secrets "$entry"; then
        log "SKIPPING $entry due to secret content"
        continue
      fi
      copy_with_dedupe "$entry" "$dst" || log "Failed to copy $entry"
    done
  else
    # single file
    copy_with_dedupe "$src" "$(dirname "$dst")"
  fi
done

log "Sync complete"
exit 0
