<#
.SYNOPSIS
    Intune remediation (fix): removes Windows Update pause values so patch visibility returns.

.DESCRIPTION
    Removes quality update pause values from the policy key and the UX settings key.

    It deliberately does NOT touch AU\NoAutoUpdate. Keeping NoAutoUpdate means Windows still
    will not install updates on its own schedule, so your patch platform stays the single
    patching authority. The goal is visibility, not handing control back to Windows Update.

    Pair with Detect-WUPause.ps1 in an Intune remediation package. Test on a pilot ring first,
    and check that no GPO re-applies the pause on the next policy refresh. If one does, fix the
    GPO too or this will fight it forever.

.NOTES
    Runs as SYSTEM in 64-bit PowerShell. Logs to C:\ProgramData\BlueTeamScripts\WUPause.log
#>

$logDir = 'C:\ProgramData\BlueTeamScripts'
$log    = Join-Path $logDir 'WUPause.log'
New-Item -ItemType Directory -Path $logDir -Force | Out-Null
function Write-Log([string]$msg) {
    "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  $msg" | Out-File -FilePath $log -Append -Encoding utf8
    Write-Output $msg
}

$targets = @(
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
       Names = @('PauseQualityUpdates', 'PauseQualityUpdatesStartTime') },
    @{ Path = 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings'
       Names = @('PauseQualityUpdatesStartTime', 'PauseQualityUpdatesEndTime', 'PauseUpdatesExpiryTime') }
)

$errors = 0
foreach ($t in $targets) {
    if (-not (Test-Path $t.Path)) { continue }
    $props = Get-ItemProperty -Path $t.Path -ErrorAction SilentlyContinue
    foreach ($n in $t.Names) {
        if ($null -eq $props.$n) { continue }
        try {
            Remove-ItemProperty -Path $t.Path -Name $n -ErrorAction Stop
            Write-Log "Removed $($t.Path)\$n (was: $($props.$n))"
        } catch {
            $errors++
            Write-Log "FAILED to remove $($t.Path)\$n : $($_.Exception.Message)"
        }
    }
}

$au = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU'
$noAuto = (Get-ItemProperty -Path $au -Name NoAutoUpdate -ErrorAction SilentlyContinue).NoAutoUpdate
Write-Log "AU\NoAutoUpdate left as: $(if ($null -eq $noAuto) { 'not set' } else { $noAuto })"

if ($errors -gt 0) { exit 1 }
Write-Log 'Remediation complete. Next scan cycle should report missing updates again.'
exit 0
