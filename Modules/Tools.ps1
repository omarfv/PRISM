function Get-LocalTool([string]$Relative) {
    $path=Join-Path $script:Root $Relative
    if (!(Test-Path -LiteralPath $path -PathType Leaf)) { $path=Join-Path $script:DataRoot $Relative }
    if (!(Test-Path -LiteralPath $path -PathType Leaf)) { throw "Missing local tool: $path. Copy your original portable files into the local PRISM Tools folder (see README)." }
    $path
}
function Start-Autoruns {
    $cached=@(Get-ChildItem -LiteralPath $script:Cache -Directory -Filter 'Autoruns-*' | Sort-Object LastWriteTime -Descending | ForEach-Object { Join-Path $_.FullName 'Autoruns64.exe' } | Where-Object { Test-Path -LiteralPath $_ })
    if ($cached.Count) { $exe=$cached[0] } else {
        $zip=Get-Download 'https://download.sysinternals.com/files/Autoruns.zip' 'Autoruns.zip'
        $dir=Expand-PrismZip $zip 'Autoruns'; $exe=Join-Path $dir 'Autoruns64.exe'
    }
    Assert-Signed $exe 'Microsoft Corporation'
    Start-Process $exe; $script:ManualRequired=$true
}
function Start-MSIUtility {
    $exe=Get-LocalTool 'Tools\MSI\MSI_util_v3.exe'
    Write-PrismLog "User-supplied tool SHA256: $((Get-FileHash -LiteralPath $exe).Hash). No security scan performed by PRISM."
    if (!(Confirm-Prism 'Open your MSI Utility V3 executable')) { $script:ManualRequired=$true; return }
    Start-Process $exe; $script:ManualRequired=$true
}
function Start-DeviceCleanup {
    $exe=Get-LocalTool 'Tools\DeviceCleanup\DeviceCleanup.exe'
    $dir=Join-Path $script:Cache 'DeviceCleanup'; [void](New-Item -ItemType Directory -Path $dir -Force)
    $dest=Join-Path $dir 'DeviceCleanup.exe'; Copy-Item -LiteralPath $exe -Destination $dest -Force
    $ini=Join-Path $dir 'DeviceCleanup.ini'
    if (!(Test-Path -LiteralPath $ini)) { Copy-Item -LiteralPath (Get-LocalTool 'Tools\DeviceCleanup\DeviceCleanup.ini') -Destination $ini }
    Write-PrismLog "User-supplied Device Cleanup SHA256: $((Get-FileHash -LiteralPath $dest).Hash)"
    if (!(Confirm-Prism 'Open Device Cleanup; no devices will be removed by PRISM')) { $script:ManualRequired=$true; return }
    Start-Process $dest -WorkingDirectory $dir; $script:ManualRequired=$true
}
