param([string] $Zip)
$ErrorActionPreference = 'Stop'
$dir = Join-Path (Split-Path $PSScriptRoot) '.work/sdk'
$version = '0.22.0-rc.2'
$name = "lin-$version-windows-x86_64"
$expected = '509e5878936ce208b080292743827bed8563ec2e96ccbb1c474c56c1680385d6'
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
