param([string] $Zip)
$ErrorActionPreference = 'Stop'
$dir = Join-Path (Split-Path $PSScriptRoot) '.work/sdk'
$name = 'lin-0.20.2-windows-x86_64'
$expected = 'b29138ff63e0eac49ac943854169b624d8acdbabae996ff02a15f6b72a025c7b'
[void][IO.Directory]::CreateDirectory($dir)
if (!$Zip) {
    $Zip = Join-Path $dir "$name.zip"
    if (!(Test-Path -LiteralPath $Zip)) {
        $url = "https://github.com/linlang-dev/lin/releases/download/0.20.2/$name.zip"
        Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile "$Zip.part"
        if ((& "$PSScriptRoot/sha256.ps1" "$Zip.part") -ne $expected) { throw 'Lin SHA-256 mismatch.' }
        Move-Item -LiteralPath "$Zip.part" -Destination $Zip
    }
}
if ((& "$PSScriptRoot/sha256.ps1" $Zip) -ne $expected) { throw 'Lin SHA-256 mismatch.' }
Expand-Archive -LiteralPath $Zip -DestinationPath $dir -Force
& "$dir/$name/bin/lin.exe" version
if ($LASTEXITCODE) { throw 'Failed to run the extracted compiler.' }
