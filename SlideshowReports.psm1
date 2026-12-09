Set-StrictMode -Version Latest

# Speed reports: after every render each machine writes a short report of its
# hardware, how it rendered and how fast, and sends it to the owner's Google
# Form. With reports from every machine the tool runs on, speed work can be
# judged on real numbers instead of on the one laptop that is tested by hand.
#
# A report never holds a file or folder name, a channel name, or a Windows
# user or computer name: paths in error text are cut down to their extension.
# Reports wait in a folder and are sent by Send-SpeedReports.ps1 in its own
# hidden process, so a slow or missing network never holds up a render.
#
# Turning reports off is a file, not a setting: settings.json is rewritten
# from the window's controls on every save and would drop a key it does not
# know.

# The Google Form that collects the reports: its formResponse address and the
# entry id of its one paragraph question. Empty means reports are kept on the
# machine but not sent.
$script:ReportFormUrl = 'https://docs.google.com/forms/d/e/1FAIpQLSfdU4TSv1fh995jCLACoTioFxYRh7Go6ZH6mGkmOju4Te6G1Q/formResponse'
$script:ReportFormEntry = 'entry.1810264059'

function Get-SpeedReportRoot {
    param([Parameter(Mandatory = $true)][string]$DataRoot)
    return (Join-Path $DataRoot 'speed-reports')
}

function Test-SpeedReportsEnabled {
    param([Parameter(Mandatory = $true)][string]$DataRoot)
    return -not (Test-Path -LiteralPath (Join-Path $DataRoot 'speed-reports-off') -PathType Leaf)
}

function Set-SpeedReportsEnabled {
    param([Parameter(Mandatory = $true)][string]$DataRoot, [Parameter(Mandatory = $true)][bool]$Enabled)
    $marker = Join-Path $DataRoot 'speed-reports-off'
    if ($Enabled) { Remove-Item -LiteralPath $marker -Force -ErrorAction SilentlyContinue }
    else {
        New-Item -ItemType Directory -Path $DataRoot -Force | Out-Null
        [IO.File]::WriteAllText($marker, 'Speed reports are off. Delete this file, or press the button in CreatorFlow, to turn them on.', [Text.UTF8Encoding]::new($false))
        # Reports already waiting are not sent either.
        Remove-Item -LiteralPath (Get-SpeedReportRoot -DataRoot $DataRoot) -Recurse -Force -ErrorAction SilentlyContinue
    }
}

function Get-SpeedReportMachineId {
    # A random id made once per machine, so its reports can be told apart and
    # followed over time without naming the computer or its user.
    param([Parameter(Mandatory = $true)][string]$DataRoot)
    $path = Join-Path $DataRoot 'machine-id.txt'
    try {
        if (Test-Path -LiteralPath $path -PathType Leaf) {
            $id = ([IO.File]::ReadAllText($path)).Trim()
            if ($id -match '^[0-9a-f]{12}$') { return $id }
        }
        $id = ([guid]::NewGuid().ToString('N')).Substring(0, 12)
        New-Item -ItemType Directory -Path $DataRoot -Force | Out-Null
        [IO.File]::WriteAllText($path, $id, [Text.UTF8Encoding]::new($false))
        return $id
    }
    catch { return 'unknown' }
}

function Protect-ReportText {
    # Error text names the files it failed on, and file paths carry channel
    # and user names. Keep only what kind of file it was.
    param([string]$Text, [int]$MaximumLength = 1500)
    if ([string]::IsNullOrWhiteSpace($Text)) { return '' }
    $clean = [regex]::Replace($Text, '(?i)(?:[a-z]:|\\\\[^\\\s]+)\\[^\r\n"''<>|]*?\.([a-z0-9]{2,5})\b', '<file>.$1')
    $clean = [regex]::Replace($clean, '(?i)(?:[a-z]:|\\\\[^\\\s]+)\\[^\s"''<>|]*', '<folder>')
    $clean = [regex]::Replace($clean, '\s+', ' ').Trim()
    if ($clean.Length -gt $MaximumLength) { $clean = $clean.Substring(0, $MaximumLength) + '...' }
    return $clean
}

function Get-SpeedReportMachineInfo {
    # What decides render speed and is not already in the calibration line.
    $info = [ordered]@{ Cpu = ''; Cores = 0; Threads = [Environment]::ProcessorCount; RamGb = 0; RamSlots = ''; RamSpeed = 0; Gpus = @(); Power = ''; PowerMode = ''; Windows = '' }
    try {
        $cpu = @(Get-CimInstance -ClassName Win32_Processor -ErrorAction Stop)[0]
        $info.Cpu = ([string]$cpu.Name).Trim()
        $info.Cores = [int]$cpu.NumberOfCores
    }
    catch {}
    try { $info.RamGb = [Math]::Round((Get-CimInstance -ClassName Win32_ComputerSystem -ErrorAction Stop).TotalPhysicalMemory / 1GB, 1) } catch {}
    try {
        # One stick in a two-slot laptop halves what integrated graphics can
        # read, and Intel then names its Iris Xe chip "UHD Graphics".
        $sticks = @(Get-CimInstance -ClassName Win32_PhysicalMemory -ErrorAction Stop)
        $slots = 0
        try { foreach ($array in @(Get-CimInstance -ClassName Win32_PhysicalMemoryArray -ErrorAction Stop)) { $slots += [int]$array.MemoryDevices } } catch {}
        $info.RamSlots = if ($slots -gt 0) { "$($sticks.Count) of $slots" } else { "$($sticks.Count)" }
        $speeds = @($sticks | ForEach-Object { if ($_.PSObject.Properties['ConfiguredClockSpeed'] -and [int]$_.ConfiguredClockSpeed -gt 0) { [int]$_.ConfiguredClockSpeed } else { [int]$_.Speed } } | Where-Object { $_ -gt 0 })
        if ($speeds.Count -gt 0) { $info.RamSpeed = ($speeds | Measure-Object -Minimum).Minimum }
    }
    catch {}
    try {
        $info.Gpus = @(Get-CimInstance -ClassName Win32_VideoController -ErrorAction Stop | Sort-Object Name | ForEach-Object { "$(([string]$_.Name).Trim()) ($([string]$_.DriverVersion))" })
    }
    catch {}
    try {
        $batteries = @(Get-CimInstance -ClassName Win32_Battery -ErrorAction Stop)
        if ($batteries.Count -eq 0) { $info.Power = 'desktop' }
        else {
            # BatteryStatus 1 is "discharging"; anything else means the charger is in.
            $info.Power = if ([int]$batteries[0].BatteryStatus -eq 1) { "battery $([int]$batteries[0].EstimatedChargeRemaining)%" } else { "charger $([int]$batteries[0].EstimatedChargeRemaining)%" }
        }
    }
    catch {}
    try {
        # The Windows 11 power-mode slider is an overlay on the power plan.
        $key = Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Power\User\PowerSchemes' -ErrorAction Stop
        $onBattery = $info.Power -like 'battery*'
        $overlay = if ($onBattery -and $key.PSObject.Properties['ActiveOverlayDcPowerScheme']) { [string]$key.ActiveOverlayDcPowerScheme }
                   elseif ($key.PSObject.Properties['ActiveOverlayAcPowerScheme']) { [string]$key.ActiveOverlayAcPowerScheme } else { '' }
        $info.PowerMode = switch ($overlay.ToLowerInvariant()) {
            'ded574b5-45a0-4f42-8737-46345c09c238' { 'best performance' }
            '961cc777-2547-4f9d-8174-7d86181b8a7a' { 'best power efficiency' }
            '3af9b8d9-7c97-431d-ad78-34a8bfea439f' { 'better battery' }
            '00000000-0000-0000-0000-000000000000' { 'balanced' }
            '' { 'balanced' }
            default { $overlay }
        }
    }
    catch {}
    try { $info.Windows = [string](Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction Stop).Version } catch {}
    return $info
}

function Save-SpeedReport {
    # Queues one report. Never throws: a report must not be able to fail a
    # render that has otherwise finished.
    param(
        [Parameter(Mandatory = $true)][string]$DataRoot,
        [Parameter(Mandatory = $true)][System.Collections.IDictionary]$Fields
    )
    try {
        if (-not (Test-SpeedReportsEnabled -DataRoot $DataRoot)) { return }
        $report = [ordered]@{ Report = 1; TimeUtc = [DateTime]::UtcNow.ToString('yyyy-MM-ddTHH:mm:ssZ'); Machine = Get-SpeedReportMachineId -DataRoot $DataRoot }
        foreach ($key in $Fields.Keys) { $report[$key] = $Fields[$key] }
        $report['Hardware'] = Get-SpeedReportMachineInfo
        $root = Get-SpeedReportRoot -DataRoot $DataRoot
        New-Item -ItemType Directory -Path $root -Force | Out-Null
        $name = "$([DateTime]::UtcNow.ToString('yyyyMMddHHmmss'))-$(([guid]::NewGuid().ToString('N')).Substring(0, 6)).json"
        [IO.File]::WriteAllText((Join-Path $root $name), ($report | ConvertTo-Json -Depth 5 -Compress), [Text.UTF8Encoding]::new($false))
    }
    catch {}
}

function Start-SpeedReportSender {
    # Sends whatever is waiting from a hidden process of its own.
    param([Parameter(Mandatory = $true)][string]$DataRoot, [Parameter(Mandatory = $true)][string]$AppRoot)
    try {
        if ([string]::IsNullOrWhiteSpace($script:ReportFormUrl)) { return }
        if (-not (Test-SpeedReportsEnabled -DataRoot $DataRoot)) { return }
        $root = Get-SpeedReportRoot -DataRoot $DataRoot
        if (-not (Test-Path -LiteralPath $root -PathType Container)) { return }
        if (@(Get-ChildItem -LiteralPath $root -Filter '*.json' -File -ErrorAction SilentlyContinue).Count -eq 0) { return }
        $script = Join-Path $AppRoot 'Send-SpeedReports.ps1'
        if (-not (Test-Path -LiteralPath $script -PathType Leaf)) { return }
        $startInfo = [Diagnostics.ProcessStartInfo]::new('powershell.exe', "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$script`" -DataRoot `"$DataRoot`"")
        $startInfo.UseShellExecute = $false
        $startInfo.CreateNoWindow = $true
        [void][Diagnostics.Process]::Start($startInfo)
    }
    catch {}
}

function Send-QueuedSpeedReports {
    # Posts each waiting report to the form and removes it once accepted.
    # Reports that keep failing are dropped after two weeks.
    param([Parameter(Mandatory = $true)][string]$DataRoot)
    if ([string]::IsNullOrWhiteSpace($script:ReportFormUrl) -or [string]::IsNullOrWhiteSpace($script:ReportFormEntry)) { return 0 }
    if (-not (Test-SpeedReportsEnabled -DataRoot $DataRoot)) { return 0 }
    $root = Get-SpeedReportRoot -DataRoot $DataRoot
    if (-not (Test-Path -LiteralPath $root -PathType Container)) { return 0 }
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $sent = 0
    foreach ($file in @(Get-ChildItem -LiteralPath $root -Filter '*.json' -File | Sort-Object Name)) {
        if ($file.LastWriteTimeUtc -lt [DateTime]::UtcNow.AddDays(-14)) { Remove-Item -LiteralPath $file.FullName -Force -ErrorAction SilentlyContinue; continue }
        try {
            $text = [IO.File]::ReadAllText($file.FullName, [Text.Encoding]::UTF8)
            $body = "$([Uri]::EscapeDataString($script:ReportFormEntry))=$([Uri]::EscapeDataString($text))"
            $response = Invoke-WebRequest -Uri $script:ReportFormUrl -Method Post -Body $body -ContentType 'application/x-www-form-urlencoded; charset=utf-8' -UseBasicParsing -TimeoutSec 20 -ErrorAction Stop
            if ([int]$response.StatusCode -ge 200 -and [int]$response.StatusCode -lt 300) {
                Remove-Item -LiteralPath $file.FullName -Force -ErrorAction SilentlyContinue
                $sent++
            }
        }
        catch { break }
    }
    return $sent
}

Export-ModuleMember -Function @(
    'Get-SpeedReportRoot',
    'Test-SpeedReportsEnabled',
    'Set-SpeedReportsEnabled',
    'Get-SpeedReportMachineId',
    'Protect-ReportText',
    'Get-SpeedReportMachineInfo',
    'Save-SpeedReport',
    'Start-SpeedReportSender',
    'Send-QueuedSpeedReports'
)
