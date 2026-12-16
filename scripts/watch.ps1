# Run beside one Godot process. The engine polls the completed .lbc on its main thread.
param([string] $Lin, [string] $Meta, [Diagnostics.Process] $Player)

$ErrorActionPreference = 'Stop'
$policy = Join-Path (Split-Path $PSScriptRoot) 'src/policy.lin'
$live = $env:PARCEL_WATCH
$last = [IO.File]::ReadAllText($policy)
$id = 2
Write-Host 'Watching src/policy.lin. Close the game to stop.'
while (!$Player.WaitForExit(180)) {
    if (!(Test-Path -LiteralPath $policy)) { continue }
    try {
        $text = [IO.File]::ReadAllText($policy)
        if ($text -ceq $last) { continue }
        Start-Sleep -Milliseconds 150
        if ([IO.File]::ReadAllText($policy) -cne $text) { continue }
        $last = $text
        $next = "$live.$id.lbc"
        & $Lin patch --baseline $Meta --patch-id $id -o $next
        $id++
        if ($LASTEXITCODE) {
            Write-Warning 'Build failed. Keeping the last working rule.'
        } elseif (!(Test-Path -LiteralPath $next)) {
            # Lin emits no file when the source matches the baseline.
            if (Test-Path -LiteralPath $live) { Remove-Item -LiteralPath $live }
            Write-Host 'Back to baseline.'
        } elseif (Test-Path -LiteralPath $live) {
            [IO.File]::Replace($next, $live, "$live.previous")
            Remove-Item -LiteralPath "$live.previous"
        } else {
            [IO.File]::Move($next, $live)
        }
    } catch {
        $last = ''
        Write-Warning $_
    }
}
if (Test-Path -LiteralPath $live) { Remove-Item -LiteralPath $live }
if ($Player.ExitCode) { throw "Godot failed ($($Player.ExitCode))." }
