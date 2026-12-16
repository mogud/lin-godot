# Invoked by dev.ps1 after a successful build and resource import.
Add-Type -AssemblyName System.IO.Compression.FileSystem
$stage = Join-Path $work ("export-" + [guid]::NewGuid().ToString('N'))
$out = Join-Path $stage 'ParcelShift'
$dist = Join-Path $root 'dist'
$zip = Join-Path $dist 'ParcelShift-Windows-x64.zip'
[void][IO.Directory]::CreateDirectory("$out/bin")
[void][IO.Directory]::CreateDirectory("$out/licenses")
[void][IO.Directory]::CreateDirectory($dist)
try {
    Invoke-ParcelGodot --path $game --export-release Windows "$out/ParcelShift.exe"
    Copy-Item -LiteralPath "$game/bin/priority.lbc" -Destination "$out/bin"
    Copy-Item -LiteralPath "$sdk/LICENSE" -Destination "$out/licenses/Lin.txt"
    Copy-Item -LiteralPath "$root/docs/Play.txt" -Destination "$out/README.txt"
    Invoke-ParcelGodot --path $game --script "$root/scripts/notices.gd" --quit-after 10 '--' "$out/licenses/Godot.txt"
    foreach ($file in 'ParcelShift.exe', 'ParcelShift.pck', 'parcel.dll', 'bin/priority.lbc', 'licenses/Godot.txt') {
        if (!(Test-Path -LiteralPath "$out/$file" -PathType Leaf)) { throw "Missing $file" }
    }

    # The editor must be beside the PCK for Godot to find the exported DLL.
    # A release template cannot run our external GDScript test driver.
    $editor = $Godot
    Copy-Item -LiteralPath $editor -Destination "$out/Probe.exe"
    try {
        $Godot = "$out/Probe.exe"
        Invoke-ParcelGodot --main-pack "$out/ParcelShift.pck" --script "$root/tests/integration.gd" --fixed-fps 30 --quit-after 900
    } finally {
        $Godot = $editor
        Remove-Item -LiteralPath "$out/Probe.exe"
    }
    $env:PARCEL_TRACE = '1'
    $smoke = & "$out/ParcelShift.exe" --headless --max-fps 60 --quit-after 202 2>&1 | ForEach-Object { "$_" }
    $smoke | Out-Host
    if ($LASTEXITCODE -or $smoke -match 'ERROR:' -or !($smoke -match 'Parcel: sorted=1 slot=0 lane=0') -or !($smoke -match 'Parcel: live handles 0')) {
        throw 'The exported Windows app failed its startup test.'
    }
    $archive = [IO.Compression.ZipFile]::Open("$stage/app.zip", 'Create')
    try {
        foreach ($file in Get-ChildItem -LiteralPath $out -Recurse -File) {
            $entry = $file.FullName.Substring($stage.Length + 1).Replace('\', '/')
            [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $file.FullName, $entry)
        }
    } finally { $archive.Dispose() }
    Move-Item -LiteralPath "$stage/app.zip" -Destination $zip -Force
    $digest = & "$PSScriptRoot/sha256.ps1" $zip
    [IO.File]::WriteAllText("$zip.sha256", $digest + '  ' + (Split-Path $zip -Leaf) + [char]10, $utf8)
    Write-Host "$zip  SHA-256 $digest"
} finally {
    $target = (Resolve-Path -LiteralPath $stage).Path
    if ((Split-Path $target) -eq $work -and (Split-Path $target -Leaf) -match '^export-[0-9a-f]{32}$') {
        Remove-Item -LiteralPath $target -Recurse -Force
    }
}
