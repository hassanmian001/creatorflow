[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$DataRoot
)

# Started hidden by CreatorFlow after a render and when the window opens.
# Sends the speed reports waiting on this machine; see SlideshowReports.psm1.
# A named mutex keeps two of these from sending the same report twice.
$ErrorActionPreference = 'Stop'
$mutex = [Threading.Mutex]::new($false, 'Local\CreatorFlowSpeedReports')
$owned = $false
try {
    try { $owned = $mutex.WaitOne(0) } catch [Threading.AbandonedMutexException] { $owned = $true }
    if (-not $owned) { exit 0 }
    Import-Module (Join-Path $PSScriptRoot 'SlideshowReports.psm1') -Force
    [void](Send-QueuedSpeedReports -DataRoot $DataRoot)
}
catch {}
finally {
    if ($owned) { $mutex.ReleaseMutex() }
    $mutex.Dispose()
}
exit 0
