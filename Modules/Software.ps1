function Install-CatalogApp([string]$Id) { Update-WingetSource; Invoke-WingetInstall $Id }
function Install-Brave {
    Install-CatalogApp 'Brave.Brave'
    $url='https://raw.githubusercontent.com/ChaoticSi1ence/SlimBrave-Neo/main/SlimBrave.ps1'
    $p=Get-Download $url 'SlimBrave.ps1' -Refresh
    Write-PrismLog 'SlimBrave is third-party code from a mutable branch. Review it before running.'
    if (Confirm-Prism 'Open downloaded SlimBrave script for review') { Start-Process notepad.exe -ArgumentList ('"'+$p+'"') -Wait }
    if (!(Confirm-Prism 'Run this downloaded SlimBrave version with your current privileges')) { $script:ManualRequired=$true; return }
    Invoke-Native powershell.exe @('-NoProfile','-ExecutionPolicy','Bypass','-File',$p)
    Write-PrismLog 'Check the selected SlimBrave policies (especially cookie/session policies).'
    $script:ManualRequired=$true
}
function Install-EpicLegacy {
    $existing=Get-InstalledApp '^Epic Games Launcher'
    if ($existing) { Write-PrismLog "Epic already installed: $($existing.DisplayVersion). Verify that it is Legacy before replacing anything."; $script:ManualRequired=$true; return }
    $p=Get-Download 'https://launcher-public-service-prod06.ol.epicgames.com/launcher/api/installer/download/EpicGamesLauncherInstaller.msi' 'EpicLegacy-x64.msi' -Refresh
    Assert-Signed $p 'Epic Games'
    Start-Installer msiexec.exe @('/i',('"'+$p+'"'),'/passive','/norestart')
    Write-PrismLog 'Legacy installer used. Future launcher updates may change dependencies.'
}
function Configure-7Zip {
    $path='HKCU:\Software\7-Zip\Options'
    Set-PrismReg SW-004 $path CascadedMenu 0
    Set-PrismReg SW-004 $path MenuIcons 0
    Set-PrismReg SW-004 $path ElimDup 1
    # Shell integration installed by official installer; 32-bit integration and Zone.Id require UI verification.
    $exe=Join-Path $env:ProgramFiles '7-Zip\7zFM.exe'
    if (!(Test-Path -LiteralPath $exe)) { throw '7-Zip File Manager was not found.' }
    Start-Process $exe
    Write-PrismLog 'MANUAL: Tools > Options > 7-Zip: enable both shell integrations, disable cascaded menu/icons, enable eliminate duplication, set Propagate Zone.Id stream to No only if desired (reduces download-origin warnings).'
    Write-PrismLog 'MANUAL: System tab: select archive extensions; confirm defaults in Windows Settings.'
    $script:ManualRequired=$true
}
function Install-7Zip { Install-CatalogApp '7zip.7zip'; Configure-7Zip }
function Install-ImageGlass {
    Install-CatalogApp 'DuongDieuPhap.ImageGlass'
    $candidates=@((Join-Path $env:ProgramFiles 'ImageGlass\ImageGlass.exe'),(Join-Path $env:LOCALAPPDATA 'Programs\ImageGlass\ImageGlass.exe'))
    $exe=$candidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    if ($exe) { Start-Process $exe -ArgumentList '--ig-set-default-viewer' -Wait }
    Start-Process 'ms-settings:defaultapps'
    Write-PrismLog 'MANUAL: select ImageGlass as default for all supported image extensions; Windows protects UserChoice.'
    $script:ManualRequired=$true
}
function Install-VLC {
    Install-CatalogApp 'VideoLAN.VLC'
    Start-Process 'ms-settings:defaultapps'
    Write-PrismLog 'MANUAL: choose VLC for supported video and audio extensions in Default apps.'
    $script:ManualRequired=$true
}
function Install-Opal {
    $p=Get-Download 'https://opalmusic.app/install.ps1' 'Opal-install.ps1' -Refresh
    Write-PrismLog "Opal official script downloaded: $p"
    Write-PrismLog 'MANUAL: review the script, then run it as your normal (non-elevated) Windows user: powershell -NoProfile -File <path>. Do not disable SmartScreen or Defender.'
    Start-Process explorer.exe -ArgumentList ('/select,"'+$p+'"')
    $script:ManualRequired=$true
}
