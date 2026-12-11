$script:AmdPage='https://www.amd.com/en/support/downloads/drivers.html/chipsets/am4/b450.html'
$script:LanUrl='https://download.gigabyte.com/FileList/Driver/mb_driver_654_w11_11.16.1123.2023.zip?v=ce9069e8489559832ac45af06b55fa81'
function Install-Chipset {
    $board=(Get-CimInstance Win32_BaseBoard).Product
    if ($board -notmatch 'B450 AORUS ELITE V2') { throw "Unexpected motherboard: $board. Use the correct AMD page manually." }
    try {
        $page=Invoke-WebRequest -Uri $script:AmdPage -UseBasicParsing -TimeoutSec 60
        $links=@([regex]::Matches($page.Content,'https://drivers\.amd\.com/drivers/amd_chipset_software_([0-9.]+)\.exe','IgnoreCase') | ForEach-Object { [pscustomobject]@{Url=$_.Value;Version=[version]$_.Groups[1].Value} } | Sort-Object Version -Descending)
        if (!$links.Count) { throw 'AMD page did not expose a recognized driver link.' }
        $p=Get-Download $links[0].Url ([IO.Path]::GetFileName($links[0].Url)) -Referer $script:AmdPage
        Assert-Signed $p 'Advanced Micro Devices|AMD'
    } catch { Open-OfficialPage $script:AmdPage "Automatic AMD download unavailable: $_. Select Windows 11 AMD Chipset Drivers, not RAID."; return }
    Start-Installer $p
}
function Install-Lan {
    $board=(Get-CimInstance Win32_BaseBoard).Product
    if ($board -notmatch 'B450 AORUS ELITE V2') { throw "Unexpected motherboard: $board" }
    $zip=Get-Download $script:LanUrl 'Realtek-LAN-W11-11.16.1123.2023.zip'
    $dir=Expand-PrismZip $zip 'RealtekLAN'
    $setup=@(Get-ChildItem -LiteralPath $dir -Recurse -File | Where-Object Name -eq 'setup.exe')
    if ($setup.Count -ne 1) { Start-Process explorer.exe $dir; Write-PrismLog 'MANUAL: select the correct LAN installer in the extracted folder.'; $script:ManualRequired=$true; return }
    Assert-Signed $setup[0].FullName 'Realtek|GIGABYTE|Gigabyte'
    Start-Installer $setup[0].FullName
}
function Start-DDU {
    $cache=Join-Path $script:Cache 'DDU'
    $exe=Get-ChildItem -LiteralPath $cache -Recurse -Filter 'Display Driver Uninstaller.exe' -File -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($exe) { Start-Process $exe.FullName; $script:ManualRequired=$true; return }
    [void](New-Item -ItemType Directory -Path $cache -Force)
    try {
        Update-WingetSource
        $wg=(Get-Command winget.exe -ErrorAction Stop).Source
        Invoke-Native $wg @('show','--id','Wagnardsoft.DisplayDriverUninstaller','--exact','--source','winget','--accept-source-agreements')
        Invoke-Native $wg @('download','--id','Wagnardsoft.DisplayDriverUninstaller','--exact','--source','winget','--download-directory',$cache,'--accept-package-agreements','--accept-source-agreements','--disable-interactivity')
        $archive=Get-ChildItem -LiteralPath $cache -File -Filter '*.zip' | Sort-Object LastWriteTime -Descending | Select-Object -First 1
        if ($archive) {
            $extracted=Join-Path $cache ('Extracted-'+(Get-FileHash -LiteralPath $archive.FullName).Hash.Substring(0,12))
            Expand-Archive -LiteralPath $archive.FullName -DestinationPath $extracted -Force
            $exe=Get-ChildItem -LiteralPath $extracted -Recurse -Filter 'Display Driver Uninstaller.exe' -File | Select-Object -First 1
            if ($exe) { Start-Process $exe.FullName; $script:ManualRequired=$true; return }
        }
        Write-PrismLog "MANUAL: WinGet downloaded DDU. Extract the vendor package into $cache and launch again. Never clean drivers automatically."
        $script:ManualRequired=$true
    } catch { Open-OfficialPage 'https://www.wagnardsoft.com/display-driver-uninstaller-ddu' "Download latest DDU from Wagnardsoft, extract to $cache, then run this item again." }
    Start-Process explorer.exe ('"'+$cache+'"')
}
function Start-NVCleanstall {
    Install-CatalogApp 'TechPowerUp.NVCleanstall'
    $dir=Join-Path $env:ProgramFiles 'NVCleanstall'; $exe=Get-ChildItem -LiteralPath $dir -Filter 'NVCleanstall.exe' -File -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($exe) { Start-Process $exe.FullName } else { Write-PrismLog 'MANUAL: open NVCleanstall from Start menu.' }
    Write-PrismLog 'Choose NVIDIA driver and components manually.'; $script:ManualRequired=$true
}
