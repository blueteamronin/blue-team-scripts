# Blue Team Scripts

PowerShell and Python tools for problems I've run into doing vulnerability management and endpoint hardening on a Windows fleet. These are generalized, rewritten versions: no company names, hostnames or internal data.

| Script | Problem it solves |
|---|---|
| [windows-update/Detect-WUPause.ps1](windows-update/Detect-WUPause.ps1) and [Remediate-WUPause.ps1](windows-update/Remediate-WUPause.ps1) | A Windows Update "pause quality updates" setting can stop the Windows Update Agent from evaluating missing patches, so your patch platform reports devices as healthy when they aren't. This Intune remediation pair finds and removes the pause values while leaving `NoAutoUpdate` alone, so your patch platform stays in control. |
| [cve-cleanup/Remove-ClassicTeamsPerUser.ps1](cve-cleanup/Remove-ClassicTeamsPerUser.ps1) | Classic Teams installs per user, inside every profile, so SYSTEM-context tooling and `Get-Package` miss it and old vulnerable copies (CVE-2023-4863 and friends) linger. This walks every profile, uninstalls and cleans up, with `-WhatIf` support. |
| [asset-reconciliation/compare_inventories.py](asset-reconciliation/compare_inventories.py) | Your EDR, RMM and vulnerability scanner never agree on how many devices you have. This normalizes hostnames across their exports and writes out exactly which devices each tool is missing. |

## Usage notes

- **Test first.** Run on a lab VM or a small pilot group before fleet-wide deployment. Every PowerShell script logs to `C:\ProgramData\BlueTeamScripts\`.
- **PowerShell** scripts target Windows PowerShell 5.1, run as SYSTEM or local admin, and work through Intune, an RMM or by hand.
- **Python** needs Python 3.9+ and `pandas` (`pip install pandas openpyxl`).

## License

MIT. Use them, adapt them, and break them in your own lab first.
