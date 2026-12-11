# First-run validation (Windows 11)

1. Review sources and SHA256 manifest. Run `PRISM.ps1 -ValidateOnly` in Windows PowerShell 5.1. Run `Tests\Smoke.ps1` from the project root; neither test should modify registry or drivers. Open UI; verify all 30 items, tabs, save/load preset, and that nothing is selected by default. Close UI without running.
2. Prefer Windows Sandbox/VM for registry and UI checks. Make an external backup on actual PC before changing drivers or power. FSOS might lack dependencies and Windows Sandbox may lack WinGet, WPF prerequisites or NVIDIA hardware.
3. Test one reversible item first: clock seconds. Run, inspect actual value, restore, and verify previous state. Then Remove Network, Game DVR, Power Throttling. Re-run and confirm initial backups preserved. Check Explorer after sign-out.
4. Verify both plans in `powercfg /list`, default GUIDs removed only after success, choose IDLE ON initially. Restore and compare original list and active GUID. Reapply if desired.
5. Install one WinGet app; verify latest manifest and installer result. For Epic check Legacy and WebView2 status before/after. For 7-Zip verify screenshot values (including 32-bit integration and Zone.Id) in Options; check Windows Default apps for all formats. Verify ImageGlass and VLC defaults by opening representative file types.
6. Verify classic Notepad opens and can open CFG via Open with. Reinstall modern Notepad if necessary. Never remove protected binaries.
7. Verify portable tools launch; antivirus scan user-supplied binaries first. DDU and NVCleanstall are manual. Do not perform DDU in the same batch as GPU profile import. Restart after drivers if required.
8. NVIDIA: inspect/export original Base Profile, check GPU-specific entry, import only after driver install and reboot. Verify every supplied setting. Use Control Panel for scaling/override and 240 Hz; keep previous values and confirm display mode before committing. Never reset global driver database automatically.
9. Test cleaner with nonessential temporary files, including a locked file and junction. Confirm only expected paths affected and roots stay intact. Prefetch optional. Do not run while installers are active.
10. Review `%LOCALAPPDATA%\PRISM\Logs` after each action. Keep alpha until real-machine results are confirmed. No FPS increase guaranteed.
