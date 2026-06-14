param(
    [string]$GodotPath = 'C:\Users\Mitchell\Documents\Godot\Godot_v4.6.3-stable_win64_console.exe',
    [string]$PythonPath = 'C:\Users\Mitchell\.cache\codex-runtimes\codex-primary-runtime\dependencies\python\python.exe',
    [switch]$IncludeExport,
    [switch]$IncludeVisualSmoke,
    [string]$ExportPreset = 'Windows Desktop',
    [string]$ExportPath = 'builds/windows/samurai_vertical_slice.exe',
    [string]$VisualSmokePath = '.cache/visual_smoke/main_menu.png'
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$CacheRoot = Join-Path $ProjectRoot '.cache/ship_check_appdata'
$FailurePattern = 'SCRIPT ERROR|ERROR:|WARNING:'
$VisualSmokeFailurePattern = 'SCRIPT ERROR|ERROR:'


function Invoke-Checked {
    param(
        [string]$Name,
        [string]$FilePath,
        [string[]]$Arguments,
        [string]$ForbiddenPattern = ''
    )

    Write-Host ""
    Write-Host "== $Name =="
    $output = & $FilePath @Arguments 2>&1
    $exitCode = $LASTEXITCODE
    $text = ($output | Out-String)
    if ($text.Trim().Length -gt 0) {
        Write-Host $text
    }

    if ($exitCode -ne 0) {
        throw "$Name failed with exit code $exitCode"
    }
    if ($ForbiddenPattern -and $text -match $ForbiddenPattern) {
        throw "$Name logged a forbidden Godot diagnostic matching: $ForbiddenPattern"
    }
}


function Invoke-GodotWithTemporaryAppData {
    param(
        [string]$Name,
        [switch]$CopyExportTemplates,
        [scriptblock]$Action
    )

    $oldAppData = $env:APPDATA
    $appDataRoot = Join-Path $CacheRoot $Name
    $env:APPDATA = $appDataRoot
    New-Item -ItemType Directory -Force -Path (Join-Path $env:APPDATA 'Godot\feature_profiles') | Out-Null
    New-Item -ItemType Directory -Force -Path (Join-Path $env:APPDATA 'Godot\app_userdata') | Out-Null
    if ($CopyExportTemplates -and $null -ne $oldAppData) {
        Copy-GodotExportTemplates -SourceAppData $oldAppData -TargetAppData $env:APPDATA
    }

    try {
        & $Action
    }
    finally {
        if ($null -eq $oldAppData) {
            Remove-Item Env:\APPDATA -ErrorAction SilentlyContinue
        }
        else {
            $env:APPDATA = $oldAppData
        }
        Remove-Item $appDataRoot -Recurse -Force -ErrorAction SilentlyContinue
    }
}


function Copy-GodotExportTemplates {
    param(
        [string]$SourceAppData,
        [string]$TargetAppData
    )

    $source = Join-Path $SourceAppData 'Godot\export_templates'
    if (-not (Test-Path -LiteralPath $source)) {
        return
    }

    $target = Join-Path $TargetAppData 'Godot\export_templates'
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $target) | Out-Null
    Copy-Item -LiteralPath $source -Destination $target -Recurse -Force
}


function Invoke-GodotChecked {
    param(
        [string]$Name,
        [string[]]$Arguments
    )

    Invoke-GodotWithTemporaryAppData -Name $Name -Action {
        Invoke-Checked -Name $Name -FilePath $GodotPath -Arguments $Arguments -ForbiddenPattern $FailurePattern
    }
}


function Invoke-GodotExport {
    param(
        [string[]]$Arguments
    )

    Invoke-GodotWithTemporaryAppData -Name 'Godot Windows export' -CopyExportTemplates -Action {
        Write-Host ""
        Write-Host "== Godot Windows export =="
        $output = & $GodotPath @Arguments 2>&1
        $exitCode = $LASTEXITCODE
        $text = ($output | Out-String)
        if ($text.Trim().Length -gt 0) {
            Write-Host $text
        }

        if ($exitCode -ne 0) {
            if ($text -match 'export template|export templates|No export template') {
                throw "Export failed because Godot export templates are missing. Install Godot 4.6.3 export templates in the editor, then rerun with -IncludeExport."
            }
            throw "Godot Windows export failed with exit code $exitCode"
        }
        if ($text -match $FailurePattern) {
            throw "Godot Windows export logged a forbidden Godot diagnostic matching: $FailurePattern"
        }
    }
}


function Invoke-PackageSmoke {
    param(
        [string]$PackagePath
    )

    $fullPath = Join-Path $ProjectRoot $PackagePath
    if (-not (Test-Path -LiteralPath $fullPath)) {
        throw "Exported package not found: $fullPath"
    }

    Invoke-GodotWithTemporaryAppData -Name 'Package smoke' -Action {
        Invoke-Checked -Name 'Package smoke' -FilePath $fullPath -Arguments @('--headless', '--quit-after', '1')
    }
}


function Invoke-VisualSmoke {
    param(
        [string]$MoviePath
    )

    $targets = @(
        @{ Scene = 'res://scenes/main.tscn'; Movie = $MoviePath; Frame = 'main_menu00000000.png' },
        @{ Scene = 'res://scenes/levels/demo_level_01.tscn'; Movie = '.cache/visual_smoke/level_01.png'; Frame = 'level_0100000000.png' },
        @{ Scene = 'res://scenes/levels/demo_level_02.tscn'; Movie = '.cache/visual_smoke/level_02.png'; Frame = 'level_0200000000.png' },
        @{ Scene = 'res://scenes/levels/demo_level_03.tscn'; Movie = '.cache/visual_smoke/level_03.png'; Frame = 'level_0300000000.png' }
    )

    foreach ($target in $targets) {
        Invoke-VisualSmokeCapture -ScenePath $target.Scene -MoviePath $target.Movie -FrameName $target.Frame
    }
}


function Invoke-VisualSmokeCapture {
    param(
        [string]$ScenePath,
        [string]$MoviePath,
        [string]$FrameName
    )

    $fullPath = Join-Path $ProjectRoot $MoviePath
    $visualDir = Split-Path -Parent $fullPath
    $firstFrame = Join-Path $visualDir $FrameName
    New-Item -ItemType Directory -Force -Path $visualDir | Out-Null
    Remove-Item -LiteralPath $firstFrame -Force -ErrorAction SilentlyContinue

    Invoke-GodotWithTemporaryAppData -Name 'Godot visual smoke' -Action {
        Invoke-Checked -Name 'Godot visual smoke' -FilePath $GodotPath -Arguments @(
            '--path', $ProjectRoot,
            $ScenePath,
            '--write-movie', $MoviePath,
            '--quit-after', '5'
        ) -ForbiddenPattern $VisualSmokeFailurePattern
    }

    if (-not (Test-Path -LiteralPath $firstFrame)) {
        throw "Visual smoke frame was not written: $firstFrame"
    }
    if ((Get-Item -LiteralPath $firstFrame).Length -le 0) {
        throw "Visual smoke frame is empty: $firstFrame"
    }
}


if (-not (Test-Path -LiteralPath $GodotPath)) {
    throw "Godot executable not found: $GodotPath"
}
if (-not (Test-Path -LiteralPath $PythonPath)) {
    throw "Python executable not found: $PythonPath"
}
if (-not (Test-Path -LiteralPath (Join-Path $ProjectRoot 'project.godot'))) {
    throw "project.godot not found at project root: $ProjectRoot"
}

New-Item -ItemType Directory -Force -Path $CacheRoot | Out-Null
Push-Location $ProjectRoot
try {
    $env:PYTHONDONTWRITEBYTECODE = '1'

    # unittest discover -s tests
    Invoke-Checked -Name 'Python static ship tests' -FilePath $PythonPath -Arguments @('-m', 'unittest', 'discover', '-s', 'tests')

    Invoke-GodotChecked -Name 'Godot import' -Arguments @('--headless', '--path', $ProjectRoot, '--import')
    Invoke-GodotChecked -Name 'Godot main scene' -Arguments @('--headless', '--path', $ProjectRoot, 'res://scenes/main.tscn', '--quit-after', '1')
    Invoke-GodotChecked -Name 'Godot level 1' -Arguments @('--headless', '--path', $ProjectRoot, 'res://scenes/levels/demo_level_01.tscn', '--quit-after', '1')
    Invoke-GodotChecked -Name 'Godot level 2' -Arguments @('--headless', '--path', $ProjectRoot, 'res://scenes/levels/demo_level_02.tscn', '--quit-after', '1')
    Invoke-GodotChecked -Name 'Godot level 3' -Arguments @('--headless', '--path', $ProjectRoot, 'res://scenes/levels/demo_level_03.tscn', '--quit-after', '1')
    # --script tests/godot/runtime_smoke.gd
    Invoke-GodotChecked -Name 'Godot runtime smoke' -Arguments @('--headless', '--path', $ProjectRoot, '--script', 'tests/godot/runtime_smoke.gd')
    # --script tests/godot/flow_smoke.gd
    Invoke-GodotChecked -Name 'Godot flow smoke' -Arguments @('--headless', '--path', $ProjectRoot, '--script', 'tests/godot/flow_smoke.gd')
    # --script tests/godot/combat_smoke.gd
    Invoke-GodotChecked -Name 'Godot combat smoke' -Arguments @('--headless', '--path', $ProjectRoot, '--script', 'tests/godot/combat_smoke.gd')
    # --script tests/godot/settings_smoke.gd
    Invoke-GodotChecked -Name 'Godot settings smoke' -Arguments @('--headless', '--path', $ProjectRoot, '--script', 'tests/godot/settings_smoke.gd')
    # --script tests/godot/progression_smoke.gd
    Invoke-GodotChecked -Name 'Godot progression smoke' -Arguments @('--headless', '--path', $ProjectRoot, '--script', 'tests/godot/progression_smoke.gd')
    # --script tests/godot/route_playtest_audit.gd
    Invoke-GodotChecked -Name 'Godot route playtest audit' -Arguments @('--headless', '--path', $ProjectRoot, '--script', 'tests/godot/route_playtest_audit.gd')

    if ($IncludeVisualSmoke) {
        Invoke-VisualSmoke -MoviePath $VisualSmokePath
    }

    if ($IncludeExport) {
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent (Join-Path $ProjectRoot $ExportPath)) | Out-Null
        Invoke-GodotExport -Arguments @('--headless', '--path', $ProjectRoot, '--export-release', $ExportPreset, $ExportPath)
        Invoke-PackageSmoke -PackagePath $ExportPath
    }

    Write-Host ""
    Write-Host "Ship checks passed."
}
finally {
    Pop-Location
    Remove-Item $CacheRoot -Recurse -Force -ErrorAction SilentlyContinue
}
