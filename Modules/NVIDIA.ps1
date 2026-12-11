function Assert-Nvidia {
    if (!(Get-CimInstance Win32_VideoController | Where-Object Name -match 'NVIDIA')) { throw 'No NVIDIA GPU detected.' }
}
function Get-NPI {
    Assert-Nvidia
    $release=Invoke-RestMethod -Uri 'https://api.github.com/repos/Orbmu2k/nvidiaProfileInspector/releases/latest' -TimeoutSec 45
    $asset=@($release.assets | Where-Object { $_.name -match '(?i)profile.?inspector.*\.zip$' -and $_.name -notmatch 'source|debug|symbols' })
    if ($asset.Count -ne 1) { throw 'Unexpected NVIDIA Profile Inspector release layout; use official releases page.' }
    $a=$asset[0]
    if ($a.browser_download_url -notmatch '^https://github\.com/Orbmu2k/nvidiaProfileInspector/releases/download/') { throw 'Unexpected release URL.' }
    $zip=Get-Download $a.browser_download_url ($release.tag_name+'-'+$a.name)
    if ($a.PSObject.Properties.Name -contains 'digest' -and $a.digest -match '^sha256:(\w{64})$') {
        if ((Get-FileHash -LiteralPath $zip).Hash -ne $Matches[1]) { throw 'NPI asset digest mismatch.' }
    } else {
        if (!(Confirm-Prism 'NPI release does not publish a SHA256 digest. Use official GitHub release anyway')) { throw 'NPI download not approved.' }
    }
    $dir=Expand-PrismZip $zip 'NPI'
    $exe=@(Get-ChildItem -LiteralPath $dir -Recurse -Filter 'nvidiaProfileInspector.exe' -File)
    if ($exe.Count -ne 1) { throw 'NPI executable not found uniquely.' }
    $exe[0].FullName
}
function Import-NvidiaProfile {
    $exe=Get-NPI; $dir=Split-Path -Parent $exe
    if (Get-Process nvidiaProfileInspector -ErrorAction SilentlyContinue) { throw 'Close NVIDIA Profile Inspector before applying a profile.' }
    $folder=Join-Path $script:Backup 'NVIDIA'; [void](New-Item -ItemType Directory -Path $folder -Force)
    $backupFile=Join-Path $folder 'original-customized.nip'
    if (!(Test-Path -LiteralPath $backupFile)) {
        $start=Get-Date
        Start-Installer $exe @('-exportCustomized')
        $export=Get-ChildItem -LiteralPath $dir -Filter '*.nip' -File | Where-Object LastWriteTime -ge $start.AddSeconds(-2) | Sort-Object LastWriteTime -Descending | Select-Object -First 1
        if (!$export) { throw 'NPI did not produce a backup; import stopped.' }
        Copy-Item -LiteralPath $export.FullName -Destination $backupFile
    }
    $src=Join-Path $script:Root 'Assets\NVIDIA\framesync.import.nip'
    if (!(Test-Path -LiteralPath $src)) { throw 'Missing normalized profile.' }
    Write-PrismLog 'Profile contains global settings and a preferred OpenGL GPU identifier. Use only on your intended NVIDIA setup.'
    if (!(Confirm-Prism 'Import all 24 supplied global 3D settings without changes')) { $script:ManualRequired=$true; return }
    Start-Process $exe -ArgumentList ('-silentImport "'+$src+'"') -WorkingDirectory $dir
    Write-PrismLog 'Import requested. Open NVIDIA Control Panel / NPI and verify all settings; silent import success is not assumed.'
    $script:ManualRequired=$true
}
function Restore-NvidiaProfile {
    $file=Join-Path $script:Backup 'NVIDIA\original-customized.nip'
    if (!(Test-Path -LiteralPath $file)) { throw 'No saved NVIDIA profile.' }
    $exe=Get-NPI
    Write-PrismLog 'MANUAL: restore the affected Base Profile to defaults first if appropriate, then import saved customized profile. Import alone may not remove new overrides. Review before applying.'
    Start-Process $exe; Start-Process explorer.exe -ArgumentList ('/select,"'+$file+'"'); $script:ManualRequired=$true
}
function Open-NvidiaPanel([string]$Instruction) {
    Assert-Nvidia
    $exe=Join-Path $env:ProgramFiles 'NVIDIA Corporation\Control Panel Client\nvcplui.exe'
    if (Test-Path -LiteralPath $exe) { Start-Process $exe } else {
        $app=Get-StartApps | Where-Object Name -match 'NVIDIA Control Panel' | Select-Object -First 1
        if ($app) { Start-Process explorer.exe ('shell:AppsFolder\'+$app.AppID) } else { Write-PrismLog 'NVIDIA Control Panel not found; install it with your driver.' }
    }
    Write-PrismLog "MANUAL: $Instruction"; $script:ManualRequired=$true
}
function Set-NvidiaScaling { Open-NvidiaPanel 'Display > Adjust desktop size and position > Full-screen > GPU > Override scaling mode set by games and programs. Apply. NVAPI automation is not validated in this alpha.' }
function Set-NvidiaAdvanced { Open-NvidiaPanel '3D Settings > Adjust image settings with preview > Use the advanced 3D image settings > Apply.' }
function Set-PrismDisplayMode {
    # Avoid changing the wrong display or leaving the screen blank in an untested alpha.
    Start-Process 'ms-settings:display-advanced'
    Open-NvidiaPanel 'Select your BenQ ZOWIE, set 1920 x 1080 and 240 Hz only if supported. Confirm the display change. This alpha does not force a mode.'
}
