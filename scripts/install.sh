#!/bin/sh
# Installer for hardcover-mcp (macOS and Linux).
#
# Downloads the pre-built binary for this machine from the latest GitHub
# release, installs it to ~/.local/bin (override with HARDCOVER_MCP_INSTALL_DIR),
# and optionally configures Claude Desktop to use it.
#
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/rickbassham/hardcover-mcp/main/scripts/install.sh | sh
set -eu

REPO="rickbassham/hardcover-mcp"
INSTALL_DIR="${HARDCOVER_MCP_INSTALL_DIR:-$HOME/.local/bin}"

os=$(uname -s)
arch=$(uname -m)

case "$os" in
Darwin)
    case "$arch" in
    arm64) target="aarch64-apple-darwin" ;;
    x86_64) target="x86_64-apple-darwin" ;;
    *)
        echo "Error: unsupported macOS architecture: $arch" >&2
        exit 1
        ;;
    esac
    config_dir="$HOME/Library/Application Support/Claude"
    ;;
Linux)
    case "$arch" in
    aarch64 | arm64) target="aarch64-unknown-linux-musl" ;;
    x86_64) target="x86_64-unknown-linux-musl" ;;
    *)
        echo "Error: unsupported Linux architecture: $arch" >&2
        exit 1
        ;;
    esac
    config_dir="$HOME/.config/Claude"
    ;;
*)
    echo "Error: this installer supports macOS and Linux." >&2
    echo "On Windows, run in PowerShell:" >&2
    echo "  irm https://raw.githubusercontent.com/$REPO/main/scripts/install.ps1 | iex" >&2
    exit 1
    ;;
esac

archive="hardcover-mcp-$target.tar.gz"
url="https://github.com/$REPO/releases/latest/download/$archive"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

echo "Downloading hardcover-mcp ($target)..."
curl -fsSL "$url" -o "$tmp/$archive"
tar xzf "$tmp/$archive" -C "$tmp"

mkdir -p "$INSTALL_DIR"
install -m 755 "$tmp/hardcover-mcp-$target/hardcover-mcp" "$INSTALL_DIR/hardcover-mcp"
bin="$INSTALL_DIR/hardcover-mcp"
echo "Installed $bin"
echo

print_manual_config() {
    cat <<EOF
To finish setup, add this to your MCP client config (for Claude Desktop:
$config_dir/claude_desktop_config.json):

  {
    "mcpServers": {
      "hardcover": {
        "command": "$bin",
        "args": [],
        "env": {
          "HARDCOVER_API_TOKEN": "YOUR_TOKEN"
        }
      }
    }
  }

Get a token at https://hardcover.app/account/api
EOF
}

# Merge the hardcover server entry into an existing (or new) Claude Desktop
# config without clobbering other settings. Reads HARDCOVER_API_TOKEN and
# HARDCOVER_MCP_BIN from the environment so the token stays out of argv.
merge_config() {
    config_file="$config_dir/claude_desktop_config.json"
    if [ "$os" = "Darwin" ]; then
        osascript -l JavaScript - "$config_file" <<'EOF'
function run(argv) {
    ObjC.import("Foundation");
    const path = argv[0];
    const env = $.NSProcessInfo.processInfo.environment;
    const bin = env.objectForKey("HARDCOVER_MCP_BIN").js;
    const token = env.objectForKey("HARDCOVER_API_TOKEN").js;
    let cfg = {};
    const data = $.NSFileManager.defaultManager.contentsAtPath(path);
    if (data) {
        const str = $.NSString.alloc.initWithDataEncoding(data, $.NSUTF8StringEncoding).js;
        if (str.trim()) cfg = JSON.parse(str);
    }
    cfg.mcpServers = cfg.mcpServers || {};
    cfg.mcpServers.hardcover = {
        command: bin,
        args: [],
        env: { HARDCOVER_API_TOKEN: token },
    };
    const out = JSON.stringify(cfg, null, 2) + "\n";
    $.NSString.alloc.initWithUTF8String(out).writeToFileAtomicallyEncodingError(path, true, $.NSUTF8StringEncoding, null);
}
EOF
    else
        python3 - "$config_file" <<'EOF'
import json, os, sys

path = sys.argv[1]
cfg = {}
if os.path.exists(path):
    with open(path) as f:
        text = f.read().strip()
    if text:
        cfg = json.loads(text)
cfg.setdefault("mcpServers", {})["hardcover"] = {
    "command": os.environ["HARDCOVER_MCP_BIN"],
    "args": [],
    "env": {"HARDCOVER_API_TOKEN": os.environ["HARDCOVER_API_TOKEN"]},
}
with open(path, "w") as f:
    json.dump(cfg, f, indent=2)
    f.write("\n")
EOF
    fi
}

# Offer Claude Desktop setup only when Claude Desktop is installed and a
# terminal is available to prompt on (curl | sh leaves stdin as the pipe,
# so prompts go through /dev/tty).
if [ -d "$config_dir" ] && sh -c 'exec </dev/tty' 2>/dev/null; then
    printf "Configure Claude Desktop to use hardcover-mcp? [Y/n] " >/dev/tty
    read -r answer </dev/tty || answer="n"
    case "$answer" in
    "" | [Yy]*)
        echo "Get your API token at https://hardcover.app/account/api" >/dev/tty
        printf "Paste your Hardcover API token: " >/dev/tty
        read -r token </dev/tty
        # The Hardcover site shows the token with a "Bearer " prefix; the
        # server adds that itself, so strip it if pasted.
        token=${token#Bearer }
        if [ -z "$token" ]; then
            echo "No token entered; skipping Claude Desktop setup." >&2
            print_manual_config
            exit 0
        fi
        if HARDCOVER_MCP_BIN="$bin" HARDCOVER_API_TOKEN="$token" merge_config; then
            echo
            echo "Claude Desktop configured. Restart Claude Desktop and you're done!"
        else
            echo "Automatic configuration failed; set it up manually:" >&2
            print_manual_config
            exit 1
        fi
        ;;
    *)
        print_manual_config
        ;;
    esac
else
    print_manual_config
fi
