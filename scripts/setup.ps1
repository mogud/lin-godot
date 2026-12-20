param([string] $Zip)
$ErrorActionPreference = 'Stop'
$dir = Join-Path (Split-Path $PSScriptRoot) '.work/sdk'
$name = 'lin-0.18.0-windows-x86_64'
$expected = '0cc6078ffaf398b6332ec9bd5ebe5679afb0b1f73700c0f52fb8b345a62c1646'
[void][IO.Directory]::CreateDirectory($dir)
if (!$Zip) {
    $Zip = Join-Path $dir "$name.zip"
    if (!(Test-Path -LiteralPath $Zip)) {
        $url = "https://github.com/linlang-dev/lin/releases/download/0.18.0/$name.zip"
        Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile "$Zip.part"
        if ((& "$PSScriptRoot/sha256.ps1" "$Zip.part") -ne $expected) { throw 'Lin SHA-256 mismatch.' }
        Move-Item -LiteralPath "$Zip.part" -Destination $Zip
    }
}
if ((& "$PSScriptRoot/sha256.ps1" $Zip) -ne $expected) { throw 'Lin SHA-256 mismatch.' }
Expand-Archive -LiteralPath $Zip -DestinationPath $dir -Force
& "$dir/$name/bin/lin.exe" version
if ($LASTEXITCODE) { throw 'Failed to run the extracted compiler.' }
