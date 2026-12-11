# PRISM
### Precision. Simplicity. Control.

Personal Windows configuration utility • Windows 11 x64 • PowerShell 5.1 + WPF • 0.1.0-alpha

**This is an initial implementation, not a tested stable release.** It is tailored to Ryzen 7 5700X3D, Gigabyte B450 AORUS ELITE V2, NVIDIA and the user's existing FSOS workflow. It does not configure FSOS or disable Windows security. No own installer, Electron, WebView2, service or telemetry. Only start selected operations. Local tool files, backups, and cache persist on disk.

## Quick start

1. Extract the personal ZIP to a folder you control, e.g. `C:\PRISM` (do not run the script from inside the ZIP). Inspect the PowerShell source. Keep the folder private and writable only by trusted users.
2. Open **64-bit Windows PowerShell as administrator under your usual Windows account**, not a different administrator's credentials. Run:

```powershell
powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File "C:\PRISM\PRISM.ps1"
```

Alternatively right-click `Start-PRISM.cmd` and choose Run as administrator.

`Bypass` applies only to this PowerShell process. No system-wide execution policy changes. No changes are applied when the UI opens. Select only what you need, then Run selected. A separate console displays confirmations and interactive progress. The WPF UI shows logs and results. A status of `Manual / Verify` is not a verified success. A failed operation will be logged and remaining selected operations can proceed. If restart is requested, restart manually and choose Resume pending. Do not resume without reviewing partial changes. No scheduled tasks are created.

## Features (30 selectable operations)

| Tab | Actions |
|---|---|
| Drivers | AMD B450 chipset, exact Gigabyte Windows 11 LAN archive, DDU, NVCleanstall |
| Software | Brave + SlimBrave-Neo, Steam, Epic Legacy, Discord, 7-Zip, ImageGlass, VLC, Window Centering Helper, Revo Free, Opal |
| Tweaks | Hide Network namespace, classic Notepad, two original power plans, Game DVR, power throttling, clock seconds |
| NVIDIA | Import original 24-setting global profile, GPU full-screen scaling, 1080p/240Hz, advanced 3D settings |
| Tools | Autoruns, MSI Utility V3, Device Cleanup + original INI |
| Maintenance | User temp, Windows temp, Prefetch |

### What is automated in alpha / what is not

- Registry: original value, type and prior existence saved in CLIXML before changes. Existing matching values skipped. Network key exported before deletion. Restore selected restores supported changes; later manual changes to the same entries can be overwritten by restoration, so review the backup. Parent registry keys created by Windows or PRISM may remain. Restart Explorer/sign out if necessary.
- Power plans: import both original POW files, check plan names, activate selected plan (default IDLE ON), back up and remove only the four known Microsoft GUIDs. Preserve other custom plans. Restore initial active plan, backed-up standard plans and remove PRISM-created plans. Matching preexisting custom plan names are reused rather than overwritten; their settings are not compared byte-for-byte.
- Notepad: check legacy executable/capability before removing modern app for current user; remove `NoOpenWith`, create Start shortcut. App alias and actual association may require manual settings. Restoring the Microsoft Store application is manual. Never replace protected system files.
- Software: WinGet refreshes source and shows the available package version before installing. It validates manifest hashes. Latest in WinGet may lag vendor. For FSOS without App Installer/WinGet, install WinGet from the official Microsoft release or use vendor pages manually; PRISM will log failure rather than installing unrequested dependencies. Epic uses official Legacy MSI only; existing Epic installation is left alone for manual channel checking. No guarantee future Epic updates won't introduce WebView2.
- Brave: third-party SlimBrave from requested branch; download and review first, then separate explicit approval to run. It can change between executions. No guarantee about individual policies or browser session retention. PRISM does not back up external script changes automatically.
- 7-Zip: sets three options; verifies other screenshot preferences in UI. Both context integrations, exact Zone.Id preference and current-user file associations still require checking. Zone.Id propagation off removes download-origin information; keep on if security warnings matter.
- ImageGlass and VLC: ImageGlass command registers supported formats; Windows protects current-user defaults, so final selection in Default apps remains manual. No UserChoice hash hacks, no global forced policy. Validate Classic edition before installation if catalog changes.
- Opal: official installer script downloaded for user review, then run manually from a non-elevated PowerShell. No intentional execution of unsigned vendor code under admin by PRISM. No automatic installation on this alpha.
- Chipset: detect board, inspect AMD official page for latest chipset executable, verify AMD signature, launch installer. If page changes or signature/download fails, open official page instead. LAN: uses exact Windows 11 package requested; checks board and installer signature. DDU: use local extracted folder or WinGet download, extract ZIP when possible; official download page/manual extraction fallback. Never auto-clean. NVCleanstall: WinGet then launch if found. Driver changes are not automatically reversible. Make a system backup before using drivers. DDU and driver selection stay manual.
- NVIDIA: obtains stable release from official GitHub API and verifies digest if available; otherwise requires approval. Uses documented `-exportCustomized` before importing normalized 24-setting file. A backup of customized profiles is not a complete snapshot of driver defaults; restoration is guided. Original `framesync.nip` retained; `.import.nip` has identical XML content with actual UTF-16 encoding. Preferred OpenGL GPU setting may be hardware-specific; use only on intended system. Silent import is requested, not independently verified. Resolution, refresh, scaling and advanced-preview mode open the appropriate UI with exact instructions; NVAPI changes are intentionally not forced in untested alpha.
- Portables: Autoruns from Microsoft on first launch, cached thereafter. MSI and Device Cleanup are supplied user executables, not independently scanned; approve each launch. Device Cleanup INI is seeded once and subsequent local changes preserved. No devices or startup entries are automatically removed.
- Cleaner: restricts to `%LOCALAPPDATA%\Temp` (standard user temp), `%SystemRoot%\Temp`, and `%SystemRoot%\Prefetch`. Does not follow reparse points, does not delete roots, skips failures, asks for confirmation after size estimate. Deletion is irreversible. Close apps/installers first; don't run with active Windows Update. Prefetch off in Select tab; choose explicitly. No shader/browser/game cache clearing.
- Preset saves selections, excludes drivers, launch tools, maintenance and manual display. Logs, cache, backup and preset are in `%LOCALAPPDATA%\PRISM`. Cache retains direct downloads; WinGet manages its own installer caching. No background update process. Version checks are performed by WinGet, AMD page and NPI release API when selected; Autoruns uses the first cached version until cache cleared. No separate all-component update center yet.

## Public source / distribution

The public repository contains the PRISM source and custom power/NVIDIA profiles. It excludes third-party executables and local settings files. No license has been assigned to PRISM; third-party software retains its own licenses. Do not upload the personal ZIP as a public release.

For MSI Utility and Device Cleanup, copy the original `Tools` directory from Personal Edition to `%LOCALAPPDATA%\PRISM\Tools`. It is also supported in a local source checkout. Autoruns is fetched from Microsoft and cached separately.

### Launch from GitHub

After all files are committed and the Windows smoke test passes, review `Start-Remote.ps1` and the selected revision. In Windows PowerShell, download and run the launcher (it prompts for confirmation and validates syntax before opening PRISM):

```powershell
$p = Join-Path $env:TEMP 'PRISM-Start.ps1'; Invoke-WebRequest -UseBasicParsing 'https://raw.githubusercontent.com/omarfv/PRISM/main/Start-Remote.ps1' -OutFile $p; powershell.exe -NoProfile -ExecutionPolicy Bypass -File $p
```

This convenience command trusts the current public `main` launcher. For repeatable use, replace `main` in the URL with a reviewed commit SHA and supply that same SHA as `-Commit`. No GitHub login or Git installation is needed. Downloaded revisions are stored in `%LOCALAPPDATA%\PRISM\Source`. Admin approval is required to open PRISM. Never run a revision you do not trust.

## Verification

Run `powershell.exe -NoProfile -File .\PRISM.ps1 -ValidateOnly` to check PowerShell parser + XAML XML without loading modules or changing Windows. `Tests\Smoke.ps1` loads the WPF XAML in a clean Windows environment and checks catalog/assets. GitHub Actions workflow runs these on a Windows runner after publication; this workflow has not been run by the author here. No Windows installation, driver, or registry operation was tested in the development container. Review `TESTING.md` before first real run.

## Official sources

- AMD B450: https://www.amd.com/en/support/downloads/drivers.html/chipsets/am4/b450.html
- Gigabyte Windows 11 LAN: https://download.gigabyte.com/FileList/Driver/mb_driver_654_w11_11.16.1123.2023.zip
- DDU: https://www.wagnardsoft.com/display-driver-uninstaller-ddu
- NVCleanstall: https://www.techpowerup.com/download/techpowerup-nvcleanstall/
- Epic Legacy: https://www.epicgames.com/help/c-32735058/c-31292734/epic-games-a18308251
- SlimBrave: https://github.com/ChaoticSi1ence/SlimBrave-Neo
- NPI: https://github.com/Orbmu2k/nvidiaProfileInspector
- ImageGlass: https://imageglass.org/docs/command-line-utilities
- Opal: https://opalmusic.app/
- Autoruns: https://learn.microsoft.com/sysinternals/downloads/autoruns
- Device Cleanup: https://www.uwe-sieber.de/misc_tools_e.html
