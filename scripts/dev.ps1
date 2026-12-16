param(
    [ValidateSet('build', 'run', 'watch', 'test', 'package')]
    [string] $Action = 'build',
    [string] $Lin = $env:LIN_BIN,
    [string] $Godot = $env:GODOT4
)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
$work = Join-Path $root '.work'
$game = Join-Path $root 'game'
$meta = Join-Path $work 'build/base.linmeta'
$utf8 = [Text.UTF8Encoding]::new($false)

function Invoke-ParcelLin {
    & $Lin @args
    if ($LASTEXITCODE) { throw "Lin failed ($LASTEXITCODE)." }
}

# Godot can report a load error but still exit successfully.
function Invoke-ParcelGodot {
    $output = & $Godot --headless @args 2>&1 | ForEach-Object { "$_" }
    if (($args -contains '--fixed-fps') -and !($output -match 'Parcel integration .*failed=false')) {
        $output | Out-Host
        throw 'The integration test did not finish.'
    }
    $errors = $output | Where-Object { $_ -match '^(SCRIPT )?ERROR:|^Parcel: live handles [1-9]' }
    if ($LASTEXITCODE -or $errors) {
        $output | Out-Host
        throw "Godot failed ($LASTEXITCODE)."
    }
    $output | Where-Object { $_ -match '^Parcel|^WARNING:' } | Out-Host
}

function Build-Parcel {
    [void][IO.Directory]::CreateDirectory("$work/build")
    [void][IO.Directory]::CreateDirectory("$game/bin")
    Invoke-ParcelLin build --shared --hot-update --emit-meta $meta -o "$game/bin/parcel.dll"

    # Build the patch against exactly the same package, never edit the checkout.
    $stage = Join-Path $work ("patch-" + [guid]::NewGuid().ToString('N'))
    [void][IO.Directory]::CreateDirectory("$stage/tools")
    try {
        Copy-Item -LiteralPath 'src', 'lin.toml' -Destination $stage -Recurse
        Copy-Item -LiteralPath 'tools/register' -Destination "$stage/tools" -Recurse
        Copy-Item -LiteralPath 'patches/priority.lin' -Destination "$stage/src/policy.lin" -Force
        Push-Location -LiteralPath $stage
        try {
            Invoke-ParcelLin patch --baseline $meta --patch-id 1 -o "$stage/priority.lbc"
            if (!(Test-Path -LiteralPath "$stage/priority.lbc")) { throw 'The sample patch is identical to the baseline. Restore src/policy.lin before building.' }
            Copy-Item -LiteralPath "$stage/priority.lbc" -Destination "$game/bin/priority.lbc" -Force
        }
        finally { Pop-Location }
    } finally {
        $target = (Resolve-Path -LiteralPath $stage).Path
        if ((Split-Path $target) -eq $work -and (Split-Path $target -Leaf) -match '^patch-[0-9a-f]{32}$') {
            Remove-Item -LiteralPath $target -Recurse -Force
        }
    }

    # Register our extension before the first scene import on an empty checkout.
    [void][IO.Directory]::CreateDirectory("$game/.godot")
    $list = "$game/.godot/extension_list.cfg"
    if (!(Test-Path -LiteralPath $list)) {
        [IO.File]::WriteAllText($list, 'res://parcel.gdextension' + [char]10, $utf8)
    }
    Invoke-ParcelGodot --path $game --import
}

if (!$Lin) {
    $Lin = "$work/sdk/lin-0.11.0-windows-x86_64/bin/lin.exe"
    if (!(Test-Path -LiteralPath $Lin)) { $Lin = 'lin.exe' }
}
if (!$Godot) { $Godot = 'godot.exe' }
$Lin = (Get-Command -Name $Lin -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
$Godot = (Get-Command -Name $Godot -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
$sdk = Split-Path (Split-Path $Lin)
$env:LIN_HOME = $sdk
$env:LIN_STD_DIR = "$sdk/std"
$env:LIN_RUNTIME_DIR = "$sdk/runtime"
$env:LIN_HOT_WATCH_FILE = $null
$env:PARCEL_WATCH = $null
if ((& $Lin version) -notmatch '^lin 0\.11\.0 ') { throw 'Use the Windows x64 Lin 0.11.0 release. Run scripts/setup.ps1.' }
$version = (& $Godot --version | Out-String).Trim()
if ($version -notmatch '^4\.8\.stable') { throw "Expected Godot 4.8 stable. Got $version" }

Push-Location -LiteralPath $root
try {
    Build-Parcel
    switch ($Action) {
        'run' {
            & $Godot --path $game | Out-Host
            if ($LASTEXITCODE) { throw "Godot failed ($LASTEXITCODE)." }
        }
        'watch' {
            $env:PARCEL_WATCH = Join-Path $work ("build/live-" + [guid]::NewGuid().ToString('N') + '.lbc')
            $player = Start-Process -FilePath $Godot -ArgumentList @('--path', ('"' + $game + '"')) -PassThru
            $null = $player.Handle
            & "$PSScriptRoot/watch.ps1" -Lin $Lin -Meta $meta -Player $player
        }
        'test' { Invoke-ParcelGodot --path $game --script "$root/tests/integration.gd" --fixed-fps 30 --quit-after 900 }
        'package' { . "$PSScriptRoot/package.ps1" }
    }
} finally {
    Pop-Location
}
