# Tests for install.ps1 on Windows. Runs it against stub node, npx and codex
# commands that only log how they were called, so nothing is installed.
#
#   pwsh -NoProfile -File tests/install.test.ps1
#   powershell -NoProfile -File tests/install.test.ps1
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$installer = Join-Path $root 'install.ps1'
$shell = (Get-Process -Id $PID).Path
$work = Join-Path ([System.IO.Path]::GetTempPath()) ("csr-test-" + [guid]::NewGuid())
New-Item -ItemType Directory -Path $work | Out-Null

$script:pass = 0
$script:fail = 0

function New-Stubs([string]$dir, [string]$nodeVersion, [bool]$withCodex = $true) {
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
    Set-Content -Path (Join-Path $dir 'node.cmd') -Encoding ASCII -Value "@echo off`r`nif ""%1""==""--version"" echo $nodeVersion"
    Set-Content -Path (Join-Path $dir 'npx.cmd') -Encoding ASCII -Value "@echo off`r`necho npx %*>>""%CALLS%"""
    if ($withCodex) {
        Set-Content -Path (Join-Path $dir 'codex.cmd') -Encoding ASCII -Value "@echo off`r`nif ""%1""==""--version"" goto version`r`necho codex %*>>""%CALLS%""`r`nexit /b 0`r`n:version`r`necho codex-cli 0.98.0"
    }
}

function Invoke-Installer([string]$stubs, [string[]]$arguments, [hashtable]$extraEnv = @{}) {
    $calls = Join-Path $work ("calls-" + [guid]::NewGuid() + '.txt')
    Set-Content -Path $calls -Value $null
    $saved = @{ PATH = $env:PATH; CALLS = $env:CALLS }
    foreach ($k in $extraEnv.Keys) { $saved[$k] = [Environment]::GetEnvironmentVariable($k) }
    try {
        $env:PATH = "$stubs;$env:SystemRoot\System32;$env:SystemRoot"
        $env:CALLS = $calls
        foreach ($k in $extraEnv.Keys) { [Environment]::SetEnvironmentVariable($k, $extraEnv[$k]) }
        $out = & $shell -NoProfile -ExecutionPolicy Bypass -File $installer @arguments 2>&1 | Out-String
        $code = $LASTEXITCODE
    }
    finally {
        foreach ($k in $saved.Keys) { [Environment]::SetEnvironmentVariable($k, $saved[$k]) }
    }
    $logged = @(Get-Content $calls | Where-Object { $_ } | ForEach-Object { $_.Trim() })
    return @{ Out = $out; Code = $code; Calls = $logged }
}

function Check([string]$name, [bool]$ok, $result) {
    if ($ok) { $script:pass++; Write-Host "ok   $name" }
    else {
        $script:fail++
        Write-Host "FAIL $name" -ForegroundColor Red
        if ($result) {
            Write-Host "     exit: $($result.Code)"
            Write-Host "     calls: $($result.Calls -join ' | ')"
            Write-Host "     output:`n$($result.Out)"
        }
    }
}

try {
    $good = Join-Path $work 'good'; New-Stubs $good 'v22.11.0'
    $old = Join-Path $work 'old'; New-Stubs $old 'v18.16.1'
    $noCodex = Join-Path $work 'nocodex'; New-Stubs $noCodex 'v22.11.0' $false

    $r = Invoke-Installer $good @()
    Check 'default mode exits 0' ($r.Code -eq 0) $r
    Check 'default mode runs clipy setup codex' ($r.Calls -contains 'npx -y @clipy/cli@latest setup codex') $r
    Check 'default mode runs exactly one command' ($r.Calls.Count -eq 1) $r
    Check 'default mode points to the app download' ($r.Out -match 'clipy\.online/download') $r

    $r = Invoke-Installer $good @('-SkillOnly')
    Check '-SkillOnly exits 0' ($r.Code -eq 0) $r
    Check '-SkillOnly installs the Codex skill' ($r.Calls -contains 'npx -y @clipy/cli@latest agents install codex') $r
    Check '-SkillOnly never signs in' (-not ($r.Calls | Where-Object { $_ -like '*setup*' -or $_ -like '*login*' })) $r

    $r = Invoke-Installer $noCodex @('-SkillOnly')
    Check '-SkillOnly works without the Codex CLI' ($r.Code -eq 0 -and ($r.Calls -contains 'npx -y @clipy/cli@latest agents install codex')) $r

    $r = Invoke-Installer $noCodex @() @{ CLIPY_SKILL_ONLY = '1' }
    Check 'CLIPY_SKILL_ONLY=1 acts like -SkillOnly' ($r.Calls -contains 'npx -y @clipy/cli@latest agents install codex') $r

    $r = Invoke-Installer $noCodex @()
    Check 'default mode refuses without the Codex CLI' ($r.Code -ne 0 -and $r.Out -match 'Codex CLI was not found') $r
    Check 'missing Codex CLI installs nothing' ($r.Calls.Count -eq 0) $r

    $r = Invoke-Installer $good @('-DryRun')
    Check '-DryRun prints the setup command' ($r.Out -match 'setup codex') $r
    Check '-DryRun runs nothing' ($r.Calls.Count -eq 0) $r

    $r = Invoke-Installer $good @() @{ CLIPY_CLI_VERSION = '0.21.0' }
    Check 'CLIPY_CLI_VERSION pins the CLI' ($r.Calls -contains 'npx -y @clipy/cli@0.21.0 setup codex') $r

    $r = Invoke-Installer $old @()
    Check 'old Node.js is refused' ($r.Code -ne 0 -and $r.Out -match '18\.17\.0 or later') $r
    Check 'old Node.js installs nothing' ($r.Calls.Count -eq 0) $r

    $r = Invoke-Installer $good @('-Help')
    Check '-Help exits 0 and shows usage' ($r.Code -eq 0 -and $r.Out -match 'Usage: install.ps1') $r

    # `irm ... | iex` must run the installer and leave the caller's shell alive.
    $iexScript = Join-Path $work 'iex.ps1'
    Set-Content -Path $iexScript -Value "Get-Content -Raw '$installer' | Invoke-Expression`r`nWrite-Output 'SHELL-STILL-ALIVE'"
    $calls = Join-Path $work 'calls-iex.txt'; Set-Content -Path $calls -Value $null
    $savedPath = $env:PATH
    try {
        $env:PATH = "$good;$env:SystemRoot\System32;$env:SystemRoot"; $env:CALLS = $calls
        $out = & $shell -NoProfile -ExecutionPolicy Bypass -File $iexScript 2>&1 | Out-String
    }
    finally { $env:PATH = $savedPath }
    $logged = @(Get-Content $calls | Where-Object { $_ } | ForEach-Object { $_.Trim() })
    Check 'irm | iex runs setup' ($logged -contains 'npx -y @clipy/cli@latest setup codex') @{ Out = $out; Calls = $logged }
    Check 'irm | iex does not close the shell' ($out -match 'SHELL-STILL-ALIVE') @{ Out = $out; Calls = $logged }
}
finally {
    Remove-Item -Recurse -Force $work -ErrorAction SilentlyContinue
}

Write-Host ''
Write-Host "$script:pass passed, $script:fail failed"
if ($script:fail -ne 0) { exit 1 }
