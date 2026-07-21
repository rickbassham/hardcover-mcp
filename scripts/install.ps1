# Installer for hardcover-mcp (Windows).
#
# Downloads the pre-built binary for this machine from the latest GitHub
# release, installs it to %LOCALAPPDATA%\Programs\hardcover-mcp, and
# optionally configures Claude Desktop to use it.
#
# Usage (PowerShell):
#   irm https://raw.githubusercontent.com/rickbassham/hardcover-mcp/main/scripts/install.ps1 | iex
$ErrorActionPreference = "Stop"
# Windows PowerShell 5.1 compatibility: force TLS 1.2 and skip the download
# progress bar (which slows Invoke-WebRequest to a crawl there).
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor 3072
$ProgressPreference = "SilentlyContinue"

$repo = "rickbassham/hardcover-mcp"
$target = if ($env:PROCESSOR_ARCHITECTURE -eq "ARM64") {
    "aarch64-pc-windows-msvc"
} else {
    "x86_64-pc-windows-msvc"
}

$installDir = Join-Path $env:LOCALAPPDATA "Programs\hardcover-mcp"
$bin = Join-Path $installDir "hardcover-mcp.exe"
$archive = "hardcover-mcp-$target.zip"
$url = "https://github.com/$repo/releases/latest/download/$archive"

$tmp = Join-Path ([System.IO.Path]::GetTempPath()) ([System.Guid]::NewGuid().ToString())
New-Item -ItemType Directory -Path $tmp | Out-Null
try {
    Write-Host "Downloading hardcover-mcp ($target)..."
    Invoke-WebRequest -Uri $url -OutFile (Join-Path $tmp $archive) -UseBasicParsing
    Expand-Archive -Path (Join-Path $tmp $archive) -DestinationPath $tmp
    New-Item -ItemType Directory -Force -Path $installDir | Out-Null
    Copy-Item (Join-Path $tmp "hardcover-mcp-$target\hardcover-mcp.exe") $bin -Force
    Unblock-File $bin
} finally {
    Remove-Item -Recurse -Force $tmp
}
Write-Host "Installed $bin"
Write-Host ""

$configDir = Join-Path $env:APPDATA "Claude"
$configFile = Join-Path $configDir "claude_desktop_config.json"

function Show-ManualConfig {
    Write-Host @"
To finish setup, add this to your MCP client config (for Claude Desktop:
$configFile):

  {
    "mcpServers": {
      "hardcover": {
        "command": "$($bin -replace '\\', '\\')",
        "args": [],
        "env": {
          "HARDCOVER_API_TOKEN": "YOUR_TOKEN"
        }
      }
    }
  }

Get a token at https://hardcover.app/account/api
"@
}

if (-not (Test-Path $configDir)) {
    Show-ManualConfig
    return
}

$answer = Read-Host "Configure Claude Desktop to use hardcover-mcp? [Y/n]"
if ($answer -ne "" -and $answer -notmatch "^[Yy]") {
    Show-ManualConfig
    return
}

Write-Host "Get your API token at https://hardcover.app/account/api"
$token = Read-Host "Paste your Hardcover API token"
# The Hardcover site shows the token with a "Bearer " prefix; the server adds
# that itself, so strip it if pasted.
$token = $token.Trim() -replace "^Bearer\s+", ""
if ($token -eq "") {
    Write-Host "No token entered; skipping Claude Desktop setup."
    Show-ManualConfig
    return
}

# Merge into any existing config without clobbering other settings.
$cfg = $null
if ((Test-Path $configFile) -and (Get-Content $configFile -Raw).Trim()) {
    $cfg = Get-Content $configFile -Raw | ConvertFrom-Json
}
if ($null -eq $cfg) {
    $cfg = New-Object PSObject
}
if (-not ($cfg.PSObject.Properties.Name -contains "mcpServers")) {
    $cfg | Add-Member -MemberType NoteProperty -Name mcpServers -Value (New-Object PSObject)
}
$server = [PSCustomObject]@{
    command = $bin
    args    = @()
    env     = [PSCustomObject]@{ HARDCOVER_API_TOKEN = $token }
}
if ($cfg.mcpServers.PSObject.Properties.Name -contains "hardcover") {
    $cfg.mcpServers.hardcover = $server
} else {
    $cfg.mcpServers | Add-Member -MemberType NoteProperty -Name hardcover -Value $server
}
# WriteAllText writes UTF-8 without a BOM (Set-Content -Encoding UTF8 adds one
# on Windows PowerShell 5.1, which some JSON parsers reject).
[System.IO.File]::WriteAllText($configFile, ($cfg | ConvertTo-Json -Depth 32) + "`n")

Write-Host ""
Write-Host "Claude Desktop configured. Restart Claude Desktop and you're done!"
