# Registry backup preserves type and existence, per Windows user (PRISM requires same-user elevation).
function Get-RegState([string]$Path,[string]$Name) {
    $key=Get-Item -LiteralPath $Path -ErrorAction SilentlyContinue
    if (!$key -or $Name -notin $key.GetValueNames()) { return @{Exists=$false;KeyExisted=[bool]$key} }
    @{Exists=$true;KeyExisted=$true;Kind=$key.GetValueKind($Name).ToString();Value=$key.GetValue($Name,$null,[Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)}
}
function Set-PrismReg([string]$Id,[string]$Path,[string]$Name,$Value,[string]$Kind='DWord') {
    $old=Get-RegState $Path $Name
    if ($old.Exists -and $old.Kind -eq $Kind -and "$($old.Value)" -eq "$Value") { Write-PrismLog "Already set: $Name"; return }
    $folder=Join-Path $script:Backup $Id
    [void](New-Item -ItemType Directory -Path $folder -Force)
    $sha=[Security.Cryptography.SHA256]::Create(); try {$keyId=[BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes("$Path|$Name"))).Replace('-','')} finally {$sha.Dispose()}
    $file=Join-Path $folder "$keyId.clixml"
    if (!(Test-Path -LiteralPath $file)) { @{Path=$Path;Name=$Name;Old=$old} | Export-Clixml -LiteralPath $file }
    if (!(Test-Path -LiteralPath $Path)) { [void](New-Item -Path $Path -Force) }
    $key=Get-Item -LiteralPath $Path
    $key.SetValue($Name,$Value,[Microsoft.Win32.RegistryValueKind]$Kind)
    $now=Get-RegState $Path $Name
    if (!$now.Exists -or $now.Kind -ne $Kind -or "$($now.Value)" -ne "$Value") { throw "Registry verification failed: $Name" }
    Write-PrismLog "Applied: $Path / $Name"
}
function Remove-PrismRegValue([string]$Id,[string]$Path,[string]$Name) {
    $old=Get-RegState $Path $Name
    if (!$old.Exists) { return }
    $folder=Join-Path $script:Backup $Id; [void](New-Item -ItemType Directory -Path $folder -Force)
    $file=Join-Path $folder 'removed-value.clixml'
    if (!(Test-Path -LiteralPath $file)) { @{Path=$Path;Name=$Name;Old=$old} | Export-Clixml -LiteralPath $file }
    (Get-Item -LiteralPath $Path).DeleteValue($Name,$false)
    Write-PrismLog "Removed $Name"
}
function Restore-PrismRegistry([string]$Id) {
    $folder=Join-Path $script:Backup $Id
    foreach ($file in @(Get-ChildItem -LiteralPath $folder -Filter '*.clixml' -File -ErrorAction SilentlyContinue)) {
        $b=Import-Clixml -LiteralPath $file.FullName
        if ($b.Old.Exists) {
            if (!(Test-Path -LiteralPath $b.Path)) { [void](New-Item -Path $b.Path -Force) }
            $value=$b.Old.Value
            switch ($b.Old.Kind) { 'DWord' {$value=[int]$value}; 'QWord' {$value=[long]$value}; 'Binary' {$value=[byte[]]$value}; 'MultiString' {$value=[string[]]$value} }
            (Get-Item -LiteralPath $b.Path).SetValue($b.Name,$value,[Microsoft.Win32.RegistryValueKind]$b.Old.Kind)
        } elseif (Test-Path -LiteralPath $b.Path) {
            $k=Get-Item -LiteralPath $b.Path; $k.DeleteValue($b.Name,$false)
            if (!$b.Old.KeyExisted -and $k.ValueCount -eq 0 -and $k.SubKeyCount -eq 0) { Remove-Item -LiteralPath $b.Path }
        }
        Write-PrismLog "Restored $($b.Name)"
        Remove-Item -LiteralPath $file.FullName
    }
    if ($Id -eq 'EXP-001') {
        $reg=Join-Path $folder 'Network.reg'
        if (Test-Path -LiteralPath $reg) { Invoke-Native reg.exe @('import',$reg); Remove-Item -LiteralPath $reg }
    }
}
function Remove-NetworkExplorer {
    $path='HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Desktop\NameSpace\{F02C1A0D-BE21-4350-88B0-7367FC96EF3C}'
    if (!(Test-Path -LiteralPath $path)) { Write-PrismLog 'Network already hidden.'; return }
    $dir=Join-Path $script:Backup 'EXP-001'; [void](New-Item -ItemType Directory -Path $dir -Force)
    $reg=Join-Path $dir 'Network.reg'
    if (!(Test-Path -LiteralPath $reg)) { Invoke-Native reg.exe @('export',$path.Replace('HKLM:','HKLM'),$reg,'/y') }
    Remove-Item -LiteralPath $path -Recurse -Force
    Write-PrismLog 'Network removed; restart Explorer or sign out to refresh.'
}
function Disable-GameDvr {
    Set-PrismReg GAM-001 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR' AppCaptureEnabled 0
    Set-PrismReg GAM-001 'HKCU:\System\GameConfigStore' GameDVR_Enabled 0
    Set-PrismReg GAM-001 'HKCU:\Software\Microsoft\GameBar' ShowStartupPanel 0
    Set-PrismReg GAM-001 'HKCU:\Software\Microsoft\GameBar' UseNexusForGameBarEnabled 0
    Set-PrismReg GAM-001 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR' AllowGameDVR 0
}
function Disable-PowerThrottling { Set-PrismReg PWR-002 'HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling' PowerThrottlingOff 1 }
function Show-ClockSeconds { Set-PrismReg UI-001 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' ShowSecondsInSystemClock 1; Write-PrismLog 'Sign out if the clock does not refresh.' }
function Restore-ClassicNotepad {
    $exe=Join-Path $env:windir 'System32\notepad.exe'
    $cap=Get-WindowsCapability -Online -Name 'Microsoft.Windows.Notepad.System~~~~0.0.1.0' -ErrorAction SilentlyContinue
    if (!(Test-Path -LiteralPath $exe) -or ($cap -and $cap.State -ne 'Installed')) {
        if ($cap) { Add-WindowsCapability -Online -Name $cap.Name | Out-Null }
        if (!(Test-Path -LiteralPath $exe)) { throw 'Classic Notepad unavailable; modern Notepad preserved.' }
    }
    $app=@(Get-AppxPackage -Name Microsoft.WindowsNotepad)
    if ($app.Count) {
        if (!(Confirm-Prism 'Remove modern Notepad for this user? Reinstall via Microsoft Store to undo')) { throw 'Notepad change cancelled.' }
        $app | Remove-AppxPackage -ErrorAction Stop
    }
    Remove-PrismRegValue APP-001 'HKLM:\SOFTWARE\Classes\Applications\notepad.exe' NoOpenWith
    $menu=Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs'
    $link=Join-Path $menu 'Classic Notepad.lnk'; $folder=Join-Path $script:Backup 'APP-001'; [void](New-Item -ItemType Directory -Path $folder -Force)
    if (!(Test-Path -LiteralPath $link)) {
        Set-Content -LiteralPath (Join-Path $folder 'created-link.txt') -Value $link
        $s=(New-Object -ComObject WScript.Shell).CreateShortcut($link); $s.TargetPath=$exe; $s.Save()
    }
    Write-PrismLog 'Classic Notepad shortcut created. Check Open with and app execution alias manually if necessary.'
    $script:ManualRequired=$true
}
