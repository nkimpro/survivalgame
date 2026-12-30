$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$Game = Join-Path $Root "vendor\gs-bootstrap\projects\game-zombie-zone"
$cmd = Get-Command godot -ErrorAction SilentlyContinue
if ($cmd) { $Godot = $cmd.Source }
else {
    $winget = Join-Path $env:LOCALAPPDATA "Microsoft\WinGet\Packages"
    $candidate = Get-ChildItem $winget -Directory -Filter "GodotEngine.GodotEngine_*" -ErrorAction SilentlyContinue |
        ForEach-Object { Get-ChildItem $_.FullName -File -Filter "Godot_v4.7*_win64.exe" } |
        Select-Object -First 1
    if (!$candidate) { throw "Godot 4.7.x не найден в PATH." }
    $Godot = $candidate.FullName
}
if (!(Test-Path (Join-Path $Game "project.godot"))) { throw "Сначала выполни .\setup.ps1" }
& $Godot --path $Game
