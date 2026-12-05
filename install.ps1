# Codex Screen Recorder: one-command setup for Windows (PowerShell 5.1 or 7+).
#
#   irm https://raw.githubusercontent.com/clipy-recorder/codex-screen-recorder/main/install.ps1 | iex
#
# With options (no account, skill only):
#   & ([scriptblock]::Create((irm https://raw.githubusercontent.com/clipy-recorder/codex-screen-recorder/main/install.ps1))) -SkillOnly
#
# What it does (nothing else):
#   default      runs `npx @clipy/cli setup codex`: signs you in to Clipy,
#                installs the Clipy skill for Codex and registers the Clipy MCP
#                server with `codex mcp add clipy`.
#   -SkillOnly   no account: installs only the Clipy skill for Codex
#                (`npx @clipy/cli agents install codex`).
#
# Re-running is safe. Read this file before you run it; it is short.

param(
    [switch]$SkillOnly,
    [switch]$DryRun,
    [switch]$Help
)

function Install-CodexScreenRecorder {
    param([bool]$SkillOnly, [bool]$DryRun, [bool]$Help)

    $ErrorActionPreference = 'Stop'

    $cliVersion = if ($env:CLIPY_CLI_VERSION) { $env:CLIPY_CLI_VERSION } else { 'latest' }
    $cliPackage = "@clipy/cli@$cliVersion"
    $minNode = [version]'18.17.0'

    if ($env:CLIPY_SKILL_ONLY -eq '1') { $SkillOnly = $true }

    if ($Help) {
        Write-Host @'
Codex Screen Recorder installer

Usage: install.ps1 [-SkillOnly] [-DryRun] [-Help]

  (no options)  Set up Clipy for Codex: sign in, skill, MCP server.
  -SkillOnly    No account. Install only the Clipy skill for Codex.
  -DryRun       Print the commands without running them.
  -Help         Show this help.

Environment:
  CLIPY_CLI_VERSION  Version of @clipy/cli to run (default: latest).
  CLIPY_SKILL_ONLY=1 Same as -SkillOnly (handy with `irm ... | iex`).
  CODEX_HOME         Where Codex keeps its files (default: ~/.codex).
'@
        return 0
    }

    function Step([string]$text) { Write-Host ''; Write-Host "==> $text" -ForegroundColor Green }
    function Fail([string]$text) { Write-Host "Error: $text" -ForegroundColor Red }

    # Run a native command, or print it with -DryRun. Returns its exit code.
    # Start-Process -NoNewWindow gives the command this console as-is, so the
    # interactive Clipy sign-in can prompt and open the browser.
    function Run([string]$exe, [string[]]$arguments) {
        Write-Host "> $exe $($arguments -join ' ')" -ForegroundColor DarkGray
        if ($DryRun) { return 0 }
        $path = (Get-Command $exe -CommandType Application | Select-Object -First 1).Source
        $process = Start-Process -FilePath $path -ArgumentList $arguments -NoNewWindow -Wait -PassThru
        return $process.ExitCode
    }

    Write-Host 'Codex Screen Recorder ' -NoNewline
    Write-Host '(powered by Clipy, https://github.com/clipy-recorder/clipy)' -ForegroundColor DarkGray

    Step 'Checking your system'
    if (-not (Get-Command node -ErrorAction SilentlyContinue)) {
        Fail "Node.js $minNode or later is needed. Install it from https://nodejs.org (or: winget install OpenJS.NodeJS.LTS), then run this again."
        return 1
    }
    $nodeRaw = (& node --version | Select-Object -First 1).Trim()
    $nodeClean = ($nodeRaw -replace '^v', '') -replace '[^0-9.].*$', ''
    $nodeVersion = $null
    if (-not [version]::TryParse($nodeClean, [ref]$nodeVersion) -or $nodeVersion -lt $minNode) {
        Fail "Node.js $minNode or later is needed; you have $nodeRaw. Update it from https://nodejs.org, then run this again."
        return 1
    }
    Write-Host "Node.js: $nodeRaw"
    if (-not (Get-Command npx -ErrorAction SilentlyContinue)) {
        Fail 'npx was not found. It ships with Node.js; reinstall Node.js from https://nodejs.org.'
        return 1
    }

    if (-not $SkillOnly) {
        if (-not (Get-Command codex -ErrorAction SilentlyContinue)) {
            Fail 'The Codex CLI was not found on your PATH. Install it first (https://developers.openai.com/codex/cli), or run with -SkillOnly.'
            return 1
        }
        Write-Host "Codex: $((& codex --version | Select-Object -First 1))"

        Step 'Setting up Clipy for Codex'
        Write-Host 'This signs you in to Clipy (a browser window opens), installs the Clipy skill'
        Write-Host 'and registers the Clipy MCP server with Codex. Re-running is safe.'
        $code = Run 'npx' @('-y', $cliPackage, 'setup', 'codex')
        if ($code -ne 0) { Fail "Clipy setup exited with code $code. Run: npx -y $cliPackage doctor"; return $code }
    }
    else {
        Step 'Installing the Clipy skill for Codex'
        $code = Run 'npx' @('-y', $cliPackage, 'agents', 'install', 'codex')
        if ($code -ne 0) { Fail "npx $cliPackage agents install codex exited with code $code."; return $code }
    }

    Step 'Done'
    if ($SkillOnly) {
        Write-Host 'Skill only: Codex can read Clipy links and .arec files and turn YouTube and Loom'
        Write-Host 'videos into context, without an account. For the MCP server and your Clipy'
        Write-Host 'library, run this again without -SkillOnly.'
    }
    else {
        Write-Host 'To record your screen you also need the Clipy app on your PC:'
        Write-Host '  https://clipy.online/download   (free to start: 7-day trial, no card)'
    }
    Write-Host ''
    Write-Host 'Then record with the Clipy app, start a new Codex session and try:'
    Write-Host '  "Read https://clipy.online/video/<id> and do what I asked in it."'
    Write-Host '  "Watch https://www.youtube.com/watch?v=<id> and list the setup steps."'
    Write-Host ''
    Write-Host "Something not working? Run: npx -y $cliPackage doctor"
    return 0
}

# A function and `return`, never `exit`: under `irm | iex`, exit would close your PowerShell window.
$installExitCode = Install-CodexScreenRecorder -SkillOnly $SkillOnly.IsPresent -DryRun $DryRun.IsPresent -Help $Help.IsPresent

# Report the result as the exit code only when this file was run as a script
# (powershell -File install.ps1, or .\install.ps1). Code that came through
# `irm | iex` or [scriptblock]::Create has no file, and a dot-sourced file
# shares your session: neither may call exit.
$ranFromFile = [bool]${function:Install-CodexScreenRecorder}.File
if ($ranFromFile -and $MyInvocation.InvocationName -ne '.') {
    exit $installExitCode
}
