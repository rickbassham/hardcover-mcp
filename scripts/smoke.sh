#!/usr/bin/env bash
#
# Protocol smoke test: drive the MCP server over stdio with an initialize /
# initialized / tools/list handshake and assert that
#   1. stdout advertises the get_profile tool, and
#   2. every stdout line is valid JSON (nothing but protocol on the channel).
#
# No network is touched — a dummy token is enough to list tools. Exits non-zero
# on any failure.

set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"

binary="$repo_root/target/debug/hardcover-mcp"
if [[ ! -x "$binary" ]]; then
  echo "smoke: building debug binary..." >&2
  cargo build --quiet
fi

# JSON-RPC handshake, newline-delimited (one message per line).
requests=$(cat <<'EOF'
{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"smoke","version":"0.0.0"}}}
{"jsonrpc":"2.0","method":"notifications/initialized"}
{"jsonrpc":"2.0","id":2,"method":"tools/list","params":{}}
EOF
)

stdout_file="$(mktemp)"
trap 'rm -f "$stdout_file"' EXIT

# Feed the requests; the server exits when stdin reaches EOF. Logging goes to
# stderr, so only protocol JSON should reach stdout ($stdout_file).
printf '%s\n' "$requests" \
  | HARDCOVER_API_TOKEN="dummy-token-for-smoke" "$binary" >"$stdout_file" 2>/dev/null || true

echo "smoke: server stdout ---" >&2
cat "$stdout_file" >&2
echo "smoke: ------------------" >&2

if ! grep -q "get_profile" "$stdout_file"; then
  echo "smoke: FAIL — tools/list output did not contain 'get_profile'" >&2
  exit 1
fi

# Every non-empty stdout line must parse as JSON (protocol purity).
python3 - "$stdout_file" <<'PY'
import json
import sys

path = sys.argv[1]
with open(path) as fh:
    for lineno, line in enumerate(fh, start=1):
        stripped = line.strip()
        if not stripped:
            continue
        try:
            json.loads(stripped)
        except json.JSONDecodeError as exc:
            print(f"smoke: FAIL — stdout line {lineno} is not valid JSON: {exc}", file=sys.stderr)
            print(f"  line: {stripped!r}", file=sys.stderr)
            sys.exit(1)
print("smoke: all stdout lines are valid JSON", file=sys.stderr)
PY

echo "smoke: PASS — get_profile advertised and stdout is protocol-pure JSON" >&2
