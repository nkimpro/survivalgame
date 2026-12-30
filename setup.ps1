$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"

$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$Bootstrap = Join-Path $Root "vendor\gs-bootstrap"
$Kenney = Join-Path $Root "vendor\kenney"

function Resolve-Godot {
    if ($env:GODOT -and (Test-Path $env:GODOT)) { return $env:GODOT }
    $cmd = Get-Command godot -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    $console = Get-Command godot_console -ErrorAction SilentlyContinue
    if ($console) { return $console.Source }
    $winget = Join-Path $env:LOCALAPPDATA "Microsoft\WinGet\Packages"
    if (Test-Path $winget) {
        $candidate = Get-ChildItem $winget -Directory -Filter "GodotEngine.GodotEngine_*" |
            ForEach-Object { Get-ChildItem $_.FullName -File -Filter "Godot_v4.7*_win64.exe" } |
            Select-Object -First 1
        if ($candidate) { return $candidate.FullName }
    }
    throw "Godot 4.7.x не найден. Добавь godot.exe в PATH и повтори запуск."
}

Write-Host "[1/7] Получаю зафиксированные подмодули..." -ForegroundColor Cyan
git -C $Root submodule update --init --depth 1
if ($LASTEXITCODE -ne 0) { throw "Не удалось получить git submodules." }

Write-Host "[2/7] Ограничиваю Kenney checkout нужными 3D-наборами..." -ForegroundColor Cyan
git -C $Kenney sparse-checkout init --cone
git -C $Kenney sparse-checkout set 3d/city-suburban 3d/city-commercial 3d/city-industrial 3d/city-roads 3d/modular-buildings
if ($LASTEXITCODE -ne 0) { throw "Не удалось настроить Kenney sparse-checkout." }

Write-Host "[3/7] Получаю Zombie Zone и его зависимости..." -ForegroundColor Cyan
$Projects = Join-Path $Bootstrap "projects"
& (Join-Path $Bootstrap "bootstrap.ps1") -Only @("game-zombie-zone") -Projects $Projects -Jobs 4 -FetchJobs 4
if ($LASTEXITCODE -ne 0) { throw "GameSpice bootstrap завершился с ошибкой." }

$Projects = Join-Path $Bootstrap "projects"
$Game = Join-Path $Projects "game-zombie-zone"
$MapPack = Join-Path $Projects "zombie-zone-maps"
if (!(Test-Path (Join-Path $Game "project.godot"))) { throw "Zombie Zone project.godot не найден: $Game" }
if (!(Test-Path (Join-Path $MapPack "maps"))) { throw "Zombie Zone maps checkout не найден: $MapPack" }

# Pin the upstream game and map pack. The bootstrap supplies their matching addon revisions.
$PinnedGame = "3bb31fe845d7fcb52ce29df85ccb06d60cae6d42"
$PinnedMaps = "7e48cf33cba33958b70bd84f7d5b9f2dbe131fc7"
git -C $Game fetch --quiet origin $PinnedGame
if ($LASTEXITCODE -ne 0) { throw "Не удалось получить зафиксированную версию Zombie Zone." }
git -C $Game checkout --quiet --detach $PinnedGame
if ($LASTEXITCODE -ne 0) { throw "Не удалось переключить Zombie Zone на зафиксированный commit." }
git -C $MapPack fetch --quiet origin $PinnedMaps
if ($LASTEXITCODE -ne 0) { throw "Не удалось получить зафиксированную версию zombie-zone-maps." }
git -C $MapPack checkout --quiet --detach $PinnedMaps
if ($LASTEXITCODE -ne 0) { throw "Не удалось переключить zombie-zone-maps на зафиксированный commit." }

Write-Host "[4/7] Подключаю готовые модели Kenney..." -ForegroundColor Cyan
$KitSpecs = @(
    @{ Id = "village_suburban"; Source = "city-suburban"; Target = "village_suburban"; Scale = 1.0; Credit = "Kenney City Kit Suburban (CC0 1.0)" },
    @{ Id = "village_commercial"; Source = "city-commercial"; Target = "village_commercial"; Scale = 1.0; Credit = "Kenney City Kit Commercial (CC0 1.0)" },
    @{ Id = "village_industrial"; Source = "city-industrial"; Target = "village_industrial"; Scale = 1.0; Credit = "Kenney City Kit Industrial (CC0 1.0)" },
    @{ Id = "village_roads"; Source = "city-roads"; Target = "village_roads"; Scale = 7.5; Credit = "Kenney City Kit Roads (CC0 1.0)" },
    @{ Id = "village_modular"; Source = "modular-buildings"; Target = "village_modular"; Scale = 1.0; Credit = "Kenney Modular Buildings (CC0 1.0)" }
)
$KitsPath = Join-Path $Game "props\kits.json"
$KitsDoc = Get-Content -Raw $KitsPath | ConvertFrom-Json
foreach ($kit in $KitSpecs) {
    $sourceDir = Join-Path $Kenney ("3d\" + $kit.Source)
    $targetDir = Join-Path $Game ("assets\props\" + $kit.Target)
    if (!(Test-Path $sourceDir)) { throw "Не найден набор Kenney: $sourceDir" }
    if (Test-Path $targetDir) { Remove-Item $targetDir -Recurse -Force }
    New-Item -ItemType Directory -Path $targetDir -Force | Out-Null
    Copy-Item (Join-Path $sourceDir "*") $targetDir -Recurse -Force
    $models = @(Get-ChildItem $targetDir -File -Filter "*.glb")
    if ($models.Count -eq 0) { throw "В наборе Kenney нет GLB-моделей: $sourceDir" }
    $fixed = @($models | ForEach-Object { $_.BaseName })
    $existing = @($KitsDoc.kits | Where-Object { $_.id -eq $kit.Id })
    if ($existing.Count -eq 0) {
        $entry = [pscustomobject]@{
            id = $kit.Id
            dir = "assets/props/$($kit.Target)"
            scale = [double]$kit.Scale
            credit = $kit.Credit
            fixed = $fixed
        }
        $KitsDoc.kits = @($KitsDoc.kits) + $entry
    }
}
$utf8 = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($KitsPath, ($KitsDoc | ConvertTo-Json -Depth 100), $utf8)
$KenneyLicense = Join-Path $Kenney "LICENSE.txt"
if (Test-Path $KenneyLicense) {
    Copy-Item $KenneyLicense (Join-Path $Game "assets\props\KENNEY-LICENSE.txt") -Force
}
Copy-Item (Join-Path $Root "THIRD_PARTY_NOTICES.md") (Join-Path $Game "THIRD_PARTY_NOTICES-NKIM.md") -Force

Write-Host "[5/7] Устанавливаю карту Сосновка и исключаю карты с неясными лицензиями..." -ForegroundColor Cyan
$MapSource = Join-Path $Root "content\maps\zz_sosnovka.json"
$MapTarget = Join-Path $MapPack "maps\zz_sosnovka.json"

# zombie-zone-maps contains community conversions with missing or non-commercial licences.
# Keep only this original map in the playable/exported maps folder; the upstream source repo remains untouched.
foreach ($mapDir in @((Join-Path $MapPack "maps"), (Join-Path $Game "maps"))) {
    if (Test-Path $mapDir) {
        Get-ChildItem $mapDir -File -Filter "*.json" |
            Where-Object { $_.Name -ne "zz_sosnovka.json" } |
            Remove-Item -Force
        $hulls = Join-Path $mapDir "hulls"
        if (Test-Path $hulls) { Remove-Item $hulls -Recurse -Force }
    }
}
foreach ($worldDir in @((Join-Path $MapPack "world"), (Join-Path $Game "world"))) {
    if (Test-Path $worldDir) { Remove-Item $worldDir -Recurse -Force }
}
Copy-Item $MapSource $MapTarget -Force
$GameMaps = Join-Path $Game "maps"
New-Item -ItemType Directory -Path $GameMaps -Force | Out-Null
Copy-Item $MapSource (Join-Path $GameMaps "zz_sosnovka.json") -Force

$ProvidesPath = Join-Path $MapPack "provides.json"
$Provides = Get-Content -Raw $ProvidesPath | ConvertFrom-Json
$Provides.entries = @([pscustomobject]@{
    kind = "map"; id = "zz_sosnovka"; name = "Сосновка"
    scene = "maps/zz_sosnovka.json"; map_kind = "survival"
})
[System.IO.File]::WriteAllText($ProvidesPath, ($Provides | ConvertTo-Json -Depth 100), $utf8)

$WorldConfig = Join-Path $Game "cfg\game\game-zombie-zone\config_world\game.yml"
if (Test-Path $WorldConfig) {
    $worldText = Get-Content -Raw $WorldConfig
    if ($worldText -notmatch '(?m)^map_ids:') {
        $worldText = $worldText -replace '(?m)^# map_ids: \[\]\s*$', 'map_ids: ["zz_sosnovka"]'
        [System.IO.File]::WriteAllText($WorldConfig, $worldText, $utf8)
    }
}
$ClientState = Join-Path $Game "game\zz_client_state.gd"
$clientText = Get-Content -Raw $ClientState
$clientText = $clientText.Replace("var third_person: bool = false", "var third_person: bool = true")
[System.IO.File]::WriteAllText($ClientState, $clientText, $utf8)

Write-Host "[6/7] Импортирую GLB и пересчитываю коллизии штатным инструментом..." -ForegroundColor Cyan
$Godot = Resolve-Godot
& $Godot --headless --path $Game --editor --import
if ($LASTEXITCODE -ne 0) { throw "Godot import failed with exit code $LASTEXITCODE" }
& $Godot --headless --path $Game --script tools/measure_props.gd
if ($LASTEXITCODE -ne 0) { throw "Kenney prop measurement failed with exit code $LASTEXITCODE" }

$Catalogue = Get-Content -Raw (Join-Path $Game "props\catalogue.json") | ConvertFrom-Json
$KnownProps = @{}
foreach ($prop in $Catalogue.props) { $KnownProps[$prop.id] = $true }
$MapDoc = Get-Content -Raw $MapSource | ConvertFrom-Json
$MissingProps = @($MapDoc.props | Where-Object { !$KnownProps.ContainsKey($_.id) })
if ($MissingProps.Count -gt 0) {
    $names = ($MissingProps | ForEach-Object { $_.id }) -join ", "
    throw "В каталоге отсутствуют модели карты: $names"
}

Write-Host "[7/7] Проверяю карту штатным headless-тестом..." -ForegroundColor Cyan
& $Godot --headless --path $Game res://examples/headless_maps.tscn
if ($LASTEXITCODE -ne 0) { throw "Zombie Zone headless map validation failed with exit code $LASTEXITCODE" }

Write-Host ""
Write-Host "ГОТОВО. Игровой проект: $Game" -ForegroundColor Green
Write-Host "Запуск: .\play.ps1"
Write-Host "Камера от третьего лица включена по умолчанию. В игре F5 переключает вид."
