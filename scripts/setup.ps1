param([string] $Zip)
$ErrorActionPreference = 'Stop'
$dir = Join-Path (Split-Path $PSScriptRoot) '.work/sdk'
$version = '0.22.0-rc.1'
$name = "lin-$version-windows-x86_64"
$expected = '2ab2d007149a29bce6b203a428eb5ad2f8de50ca62dde50ddc2a6ba0bef38f01'
[void][IO.Directory]::CreateDirectory($dir)
if (!$Zip) {
    $Zip = Join-Path $dir "$name.zip"
    if (!(Test-Path -LiteralPath $Zip)) {
        $url = "https://github.com/linlang-dev/lin/releases/download/$version/$name.zip"
        Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile "$Zip.part"
        if ((& "$PSScriptRoot/sha256.ps1" "$Zip.part") -ne $expected) { throw 'Lin SHA-256 mismatch.' }
        Move-Item -LiteralPath "$Zip.part" -Destination $Zip
    }
}
if ((& "$PSScriptRoot/sha256.ps1" $Zip) -ne $expected) { throw 'Lin SHA-256 mismatch.' }
Expand-Archive -LiteralPath $Zip -DestinationPath $dir -Force
& "$dir/$name/bin/lin.exe" version
if ($LASTEXITCODE) { throw 'Failed to run the extracted compiler.' }
