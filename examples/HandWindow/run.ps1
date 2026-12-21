#requires -Version 7.7
[CmdletBinding()]
param(
    [ValidateSet('play','play4k','smoke','smoke4k','once','build','hd','4k','motion','gallery')][string]$Mode = 'play',
    [switch]$Prepare,
    [ValidateRange(10,86400)][int]$Seconds = 600
)
$ErrorActionPreference = 'Stop'
$engine = Join-Path $PSScriptRoot '../../../BlackEngine'
. (Join-Path $engine 'scripts/guard.ps1')
. (Join-Path $engine 'tools/resolve-gui.ps1')
$wang = Get-Wang
$previousHome = $env:WANG_HOME
Push-Location $PSScriptRoot
try {
    $localHome = Join-Path $PSScriptRoot 'build/wang-home'
    if ($Prepare -or (Test-Path -LiteralPath (Join-Path $localHome '.verified'))) { $env:WANG_HOME = $localHome }
    if ($Prepare) {
        [void][IO.Directory]::CreateDirectory($localHome)
        # A missing typed cache needs --update. Resolve in a temporary probe
        # so a moved tag can never rewrite this example's committed lock.
        $lease = New-BeRunCache
        try {
            $probe = $lease.FullName
            Copy-Item -LiteralPath 'wang.toml' -Destination $probe
            [void][IO.Directory]::CreateDirectory((Join-Path $probe 'src'))
            Set-Content -LiteralPath (Join-Path $probe 'src/main.wang') -Value 'fn main() {}'
            Invoke-BeProcess $wang @('get','--update',$probe) 180
            [void](Get-BeGuiRoot -Editor $PSScriptRoot)
            Set-Content -LiteralPath (Join-Path $localHome '.verified') -Value 'wang-gui'
        } finally {
            Close-BeRunCache $lease
        }
    }
    [void](Get-BeGuiRoot -Editor $PSScriptRoot)
    Invoke-BeProcess $wang @('build-bin','src/main.wang','--backend','native','--no-plugins','-o','build/bin') 180
    if ($Mode -eq 'build') { return }
    $name = if ($IsWindows) { 'starfall-hand-window.exe' } else { 'starfall-hand-window' }
    $exe = Join-Path $PSScriptRoot "build/bin/$name"
    Set-Location (Join-Path $PSScriptRoot '../..')
    $argv = @()
    if ($Mode -ne 'play') { $argv = @("--$Mode") }
    if ($Mode -in 'smoke','smoke4k') { $Seconds = [Math]::Min($Seconds, 90) }
    Invoke-BeProcess $exe $argv $Seconds
} finally {
    $env:WANG_HOME = $previousHome
    Pop-Location
}
