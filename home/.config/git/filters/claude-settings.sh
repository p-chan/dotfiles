#!/usr/bin/env bash

set -euo pipefail

mode="${1:-}"

validate_json() {
  node -e '
    const { TextDecoder } = require("node:util");
    const chunks = [];
    process.stdin.on("data", (chunk) => { chunks.push(chunk); });
    process.stdin.on("end", () => {
      try {
        const input = Buffer.concat(chunks);
        const value = JSON.parse(new TextDecoder("utf-8", { fatal: true }).decode(input));
        if (value === null || Array.isArray(value) || typeof value !== "object") {
          throw new Error("Claude settings must be a JSON object");
        }
        process.stdout.write(input);
      } catch {
        console.error("invalid Claude settings JSON");
        process.exitCode = 1;
      }
    });
  '
}

case "$mode" in
  clean)
    # Claude Code が並び順を変えても意味のある差分だけが残るよう、キーと配列をソートする
    validate_json | jq -S 'walk(if type == "array" then sort else . end)'
    ;;
  smudge)
    validate_json
    ;;
  *)
    echo "Usage: claude-settings.sh <clean|smudge>" >&2
    exit 1
    ;;
esac
