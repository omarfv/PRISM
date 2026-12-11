#Requires -Version 5.1
[CmdletBinding()]
param([switch]$Worker,[string]$JobFile,[switch]$ValidateOnly)
$ErrorActionPreference='Stop'
$script:Root=$PSScriptRoot
$script:Version='0.1.0-alpha'
if ($ValidateOnly) {
    $errorsAll=@(); foreach ($f in Get-ChildItem -LiteralPath $PSScriptRoot -Filter '*.ps1' -Recurse -File) {
        $tokens=$null;$errs=$null; [void][System.Management.Automation.Language.Parser]::ParseFile($f.FullName,[ref]$tokens,[ref]$errs); $errorsAll+=@($errs)
    }
    if ($errorsAll.Count) { $errorsAll | Format-List; exit 1 }
    [xml]$x=Get-Content -LiteralPath (Join-Path $PSScriptRoot 'UI\MainWindow.xaml') -Raw
    Write-Host 'PowerShell parse and XAML XML checks passed. Runtime not tested.'; return
}
if ($PSVersionTable.PSEdition -ne 'Desktop' -or ![Environment]::Is64BitProcess -or [Environment]::OSVersion.Version.Build -lt 22000) { throw 'PRISM requires 64-bit Windows PowerShell 5.1 on Windows 11.' }
$identity=[Security.Principal.WindowsIdentity]::GetCurrent()
$principal=New-Object System.Security.Principal.WindowsPrincipal -ArgumentList $identity
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { throw 'Open Windows PowerShell as administrator under your own Windows account; run PRISM again.' }
# Do not load modules from a public/shared writable cache; use the reviewed local source folder.
foreach ($module in @('Core','Registry','Power','Software','Drivers','Tools','NVIDIA','Cleaner','Catalog')) { . (Join-Path $PSScriptRoot "Modules\$module.ps1") }
if ($Worker) {
    if (!$JobFile) { throw 'Missing job file.' }
    $job=Get-Content -LiteralPath $JobFile -Raw | ConvertFrom-Json
    $script:LogFile=[IO.Path]::ChangeExtension($JobFile,'.log')
    $stateFile=[IO.Path]::ChangeExtension($JobFile,'.state.json')
    $script:RestartNeeded=$false; $results=@(); $remaining=@($job.Ids)
    Save-Json @{Done=$false;Results=@();Remaining=$remaining;Restart=$false} $stateFile
    foreach ($id in $job.Ids) {
        $item=$script:Catalog | Where-Object { $_.Id -eq $id } | Select-Object -First 1
        $script:ManualRequired=$false; $status='Completed'; $message=''
        try {
            if (!$item) { throw "Unknown operation $id" }
            Write-PrismLog "--- $($item.Name) ---"
            if ($job.Restore) { if (!$item.Restore) { throw 'This item has no automatic restore.' }; & $item.Restore }
            else { & $item.Action }
            if ($script:ManualRequired) { $status='Manual / Verify' }
        } catch { $status='Failed';$message=$_.Exception.Message;Write-PrismLog "ERROR: $message" }
        $results+=@{Id=$id;Status=$status;Message=$message}
        $remaining=@($remaining | Where-Object { $_ -ne $id })
        Save-Json @{Done=$false;Results=$results;Remaining=$remaining;Restart=$script:RestartNeeded} $stateFile
        if ($script:RestartNeeded) { Write-PrismLog 'Batch paused for restart. Resume explicitly in PRISM.'; break }
    }
    Save-Json @{Done=$true;Results=$results;Remaining=$remaining;Restart=$script:RestartNeeded} $stateFile
    Write-PrismLog 'Batch ended. Review status in PRISM.'
    return
}
if ([Threading.Thread]::CurrentThread.GetApartmentState() -ne 'STA') { throw 'Start Windows PowerShell with -STA.' }
. (Join-Path $PSScriptRoot 'UI\MainWindow.ps1')
