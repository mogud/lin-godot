param([string] $Path)
$sha = [Security.Cryptography.SHA256]::Create()
$stream = [IO.File]::OpenRead((Resolve-Path -LiteralPath $Path).Path)
try { [BitConverter]::ToString($sha.ComputeHash($stream)).Replace('-', '').ToLowerInvariant() }
finally { $stream.Dispose(); $sha.Dispose() }
