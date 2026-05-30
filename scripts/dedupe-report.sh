#!/usr/bin/env bash
set -euo pipefail
BASE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="$BASE_DIR/logs/duplicates_report.txt"
mkdir -p "$(dirname "$OUT")"

scan_dir(){
  local dir="$1";
  if [ ! -d "$dir" ]; then return; fi
  find "$dir" -type f -printf '%f\n' 2>/dev/null | awk '{print tolower($0)}'
}

report() {
  echo "Report generated: $(date -u)" > "$OUT"
  for d in "$HOME/.claude/agents" "$HOME/.claude/skills" "$HOME/.antigravity" "$HOME/.gemini" "$HOME/.local/share/gh/extensions"; do
    echo "\n== $d ==" >> "$OUT"
    if [ -d "$d" ]; then
      scan_dir "$d" | sort | uniq -c | awk '$1>1{print $0}' >> "$OUT" || true
    else
      echo "(missing)" >> "$OUT"
    fi
  done
  echo "\nReview duplicates in $OUT"
}

report
exit 0
