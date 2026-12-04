# YFY private Secure MCP Tunnel launcher (Windows quoting fix).
# Uses OpenAI official v0.0.20 Windows release and pinned GitHub SHA-256.
# Key is entered locally and stored using Windows user-specific DPAPI encryption.
# Key is never passed as a CLI argument or written in plaintext.
$ErrorActionPreference = 'Stop'
$TunnelId = Read-Host 'Tunnel ID from OpenAI Platform'
$Version = 'v0.0.20'
$AssetName = 'tunnel-client-v0.0.20-windows-amd64.zip'
$ExpectedSHA256 = '99474aaa62ece303d7b661f2f46f932dcd560b489b540f817355da25be71bcf3'
$Url = "https://github.com/openai/tunnel-client/releases/download/$Version/$AssetName"
$Root = Join-Path $env:LOCALAPPDATA 'YFYChatTunnelPortable'
$BinDir = Join-Path $Root 'bin'
$Archive = Join-Path $Root $AssetName
$KeyFile = Join-Path $Root 'runtime-key.dpapi'
$McpJs = Join-Path (Split-Path -Parent $PSScriptRoot) 'npm-server\node_modules\@wonderwhy-er\desktop-commander\dist\index.js'
$NodeExe = (Get-Command node.exe -ErrorAction Stop).Source
$Listen = '127.0.0.1:9937'

function Say($s) { Write-Host "[YFY] $s" -ForegroundColor Cyan }
function Require($condition, $description) { if (-not $condition) { throw $description } }
function Get-KeyAsPlaintext($secure) {
  $ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
  try { return [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr) }
  finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr) }
}
try {
  Say 'Checking verified local MCP prerequisites...'
  Require (Test-Path -LiteralPath $NodeExe -PathType Leaf) "Node.js missing: $NodeExe"
  Require (Test-Path -LiteralPath $McpJs -PathType Leaf) "Desktop Commander MCP missing: $McpJs"
  if (-not (Test-Path -LiteralPath $Root)) { [void](New-Item -ItemType Directory -Path $Root -Force) }
  $Exe = Join-Path $BinDir 'tunnel-client.exe'
  if (-not (Test-Path -LiteralPath $Exe -PathType Leaf)) {
    Say "Getting official $Version Windows tunnel-client (about 28 MB)..."
    $LocalZip = Join-Path $PSScriptRoot $AssetName
    if (Test-Path -LiteralPath $LocalZip -PathType Leaf) {
      Say 'Found release archive next to launcher; checking its SHA-256.'
      Copy-Item -LiteralPath $LocalZip -Destination $Archive -Force
    } else {
      [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
      try {
        Invoke-WebRequest -UseBasicParsing -Uri $Url -OutFile $Archive -MaximumRedirection 8
      } catch {
        throw "Official download failed. Download $AssetName from https://github.com/openai/tunnel-client/releases/tag/$Version, put ZIP beside 01_START_TUNNEL.cmd, and retry. Detail: $($_.Exception.Message)"
      }
    }
    $ActualHash = (Get-FileHash -LiteralPath $Archive -Algorithm SHA256).Hash.ToLowerInvariant()
    Require ($ActualHash -eq $ExpectedSHA256) "SHA-256 mismatch. Expected $ExpectedSHA256, got $ActualHash. Execution stopped."
    Say 'Official SHA-256 verified.'
    $Extract = Join-Path $Root ('extract-' + $Version)
    if (Test-Path -LiteralPath $Extract) { Remove-Item -LiteralPath $Extract -Recurse -Force }
    [void](New-Item -Path $Extract -ItemType Directory -Force)
    Expand-Archive -LiteralPath $Archive -DestinationPath $Extract -Force
    $Discovered = Get-ChildItem -LiteralPath $Extract -Filter 'tunnel-client.exe' -File -Recurse | Select-Object -First 1
    Require ($null -ne $Discovered) 'The verified archive did not contain tunnel-client.exe.'
    if (-not (Test-Path -LiteralPath $BinDir)) { [void](New-Item -ItemType Directory -Path $BinDir -Force) }
    # Preserve bundled executable dependencies beside the CLI.
    Copy-Item -Path (Join-Path $Discovered.DirectoryName '*') -Destination $BinDir -Force -Recurse -ErrorAction Stop
    Require (Test-Path -LiteralPath $Exe -PathType Leaf) "Executable missing after unpack: $Exe"
    Say 'Official client installed locally.'
  } else {
    Say 'Reusing locally installed official tunnel-client.'
  }
  Say ('Client version: ' + ((& $Exe --version 2>&1) -join ' '))
  $SecureKey = $null
  if (Test-Path -LiteralPath $KeyFile -PathType Leaf) {
    try {
      $Stored = (Get-Content -LiteralPath $KeyFile -Raw -Encoding UTF8).Trim()
      $SecureKey = ConvertTo-SecureString $Stored -ErrorAction Stop
      Say 'Using this Windows account DPAPI-protected saved key.'
    } catch {
      Say 'Stored key could not be unlocked, prompting for a fresh one.'
      $SecureKey = $null
    }
  }
  if ($null -eq $SecureKey) {
    Write-Host ''
    Write-Host 'Paste your restricted Tunnel runtime API Key into this LOCAL prompt.' -ForegroundColor Yellow
    Write-Host 'Input is hidden. Press Enter when finished.'
    $SecureKey = Read-Host 'Tunnel runtime API Key' -AsSecureString
    $NewSecret = Get-KeyAsPlaintext $SecureKey
    Require ($NewSecret.Length -ge 15) 'Key is empty or too short.'
    $NewSecret = $null
    # This encryption is tied to the current Windows account via DPAPI.
    $Ciphertext = ConvertFrom-SecureString -SecureString $SecureKey
    [IO.File]::WriteAllText($KeyFile, $Ciphertext, [Text.UTF8Encoding]::new($false))
    Say 'Stored encrypted key using Windows DPAPI (current user only).'
  }
  $env:CONTROL_PLANE_API_KEY = Get-KeyAsPlaintext $SecureKey
  $env:CONTROL_PLANE_TUNNEL_ID = $TunnelId
  $SecureKey = $null
  # tunnel-client parses --mcp.command with a POSIX-style shell lexer.
  # Backslashes in Windows paths can be consumed by that lexer (C:\Program Files
  # becomes C:Program), so use a PATH-resolved executable and forward slashes.
  $NodeDir = Split-Path -Parent $NodeExe
  $env:PATH = "$NodeDir;$env:PATH"
  $ForwardSlashMcpJs = $McpJs.Replace('\', '/')
  Require ($ForwardSlashMcpJs -notmatch '\s') 'Desktop Commander path has whitespace; launcher needs explicit quoting.'
  $McpCommand = 'node.exe ' + $ForwardSlashMcpJs
  Say ('Validated MCP command: ' + $McpCommand)
  Write-Host ''
  Say 'Tunnel ID configured.'
  Say 'MCP: Native Desktop Commander stdio, 25 tools confirmed in prior local test.'
  Say "Dashboard after startup: http://$Listen/ui"
  Say 'The client uses outbound HTTPS to OpenAI. No public inbound port is opened.'
  Say 'Running tunnel-client in the foreground. Keep this window open.'
  Write-Host '--------------------------------------------------------------'
  & $Exe run --control-plane.tunnel-id $TunnelId --mcp.command $McpCommand --health.listen-addr $Listen
  $rc = $LASTEXITCODE
  if ($rc -ne 0) { throw "tunnel-client exited with code $rc (check its messages above)." }
} catch {
  Write-Host ''
  Write-Host '[ERROR] Setup or runtime failed:' -ForegroundColor Red
  Write-Host $_.Exception.Message -ForegroundColor Red
  Write-Host 'Official docs: https://developers.openai.com/api/docs/guides/secure-mcp-tunnels'
  exit 1
} finally {
  Remove-Item Env:CONTROL_PLANE_API_KEY -ErrorAction SilentlyContinue
  Remove-Item Env:CONTROL_PLANE_TUNNEL_ID -ErrorAction SilentlyContinue
}
