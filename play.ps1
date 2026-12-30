$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$Bootstrap = Join-Path $Root "vendor\gs-bootstrap\bootstrap.ps1"
$Projects = Join-Path $Root "vendor\gs-bootstrap\projects"

if (!(Test-Path $Bootstrap)) { throw "GameSpice bootstrap submodule не найден. Сначала выполни .\setup.ps1" }
if (!(Test-Path (Join-Path $Projects "game-zombie-zone\project.godot"))) { throw "Сначала выполни .\setup.ps1" }

$Godot = $null
if ($env:GODOT -and (Test-Path $env:GODOT)) { $Godot = $env:GODOT }
$cmd = Get-Command godot -ErrorAction SilentlyContinue
if (!$Godot -and $cmd) { $Godot = $cmd.Source }
if (!$Godot) {
    $winget = Join-Path $env:LOCALAPPDATA "Microsoft\WinGet\Packages"
    $candidate = Get-ChildItem $winget -Directory -Filter "GodotEngine.GodotEngine_*" -ErrorAction SilentlyContinue |
        ForEach-Object { Get-ChildItem $_.FullName -File -Filter "Godot_v4.7*_win64.exe" } |
        Select-Object -First 1
    if ($candidate) { $Godot = $candidate.FullName }
}
if (!$Godot) { throw "Godot 4.7.x не найден. Добавь godot.exe в PATH или задай переменную GODOT." }

$env:GODOT = $Godot
& $Bootstrap -Play "game-zombie-zone" -Projects $Projects
if ($LASTEXITCODE -ne 0) { throw "Zombie Zone завершилась с кодом $LASTEXITCODE" }
