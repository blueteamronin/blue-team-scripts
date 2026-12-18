<#
.SYNOPSIS
    Intune remediation (detection): finds Windows Update pause values that hide missing patches.

.DESCRIPTION
    When quality updates are paused through policy or the UX settings key, the Windows Update
    Agent can stop evaluating what is missing. Patch and vulnerability platforms that rely on
    that evaluation then report the device as healthy when it is not.

    Exit 0 = compliant (no pause values found).
    Exit 1 = non-compliant (pause values found), which triggers Remediate-WUPause.ps1.

.NOTES
    Runs as SYSTEM in 64-bit PowerShell. Read-only.
#>

$targets = @(
    @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
       Names = @('PauseQualityUpdates', 'PauseQualityUpdatesStartTime') },
    @{ Path = 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings'
       Names = @('PauseQualityUpdatesStartTime', 'PauseQualityUpdatesEndTime', 'PauseUpdatesExpiryTime') }
)

$found = foreach ($t in $targets) {
    if (-not (Test-Path $t.Path)) { continue }
    $props = Get-ItemProperty -Path $t.Path -ErrorAction SilentlyContinue
    foreach ($n in $t.Names) {
        if ($null -ne $props.$n -and "$($props.$n)" -ne '' -and "$($props.$n)" -ne '0') {
            "$($t.Path)\$n = $($props.$n)"
        }
    }
}

if ($found) {
    Write-Output "Pause values present: $($found -join '; ')"
    exit 1
}

Write-Output 'No Windows Update pause values found.'
exit 0
