#Requires -Version 5.1
[CmdletBinding()]
param([ValidatePattern('^[0-9a-fA-F]{40}
$ErrorActionPreference='Stop'
$repo='omarfv/PRISM'
if (!$Commit) {
    $head=Invoke-RestMethod -Uri "https://api.github.com/repos/$repo/commits/main" -Headers @{'User-Agent'='PRISM'}
    $Commit=[string]$head.sha
}
if ($Commit -notmatch '^[0-9a-fA-F]{40}$') { throw 'Invalid commit SHA.' }
if (!$Direct) {
    Write-Host "Source: https://github.com/$repo/tree/$Commit"
    Write-Host 'Alpha software. Inspect the source before running elevated.'
    if ((Read-Host 'Download and open this revision? [y/N]') -notmatch '^(y|yes)
$base=Join-Path $env:LOCALAPPDATA 'PRISM\Source'
[void](New-Item -ItemType Directory -Path $base -Force)
$work=Join-Path $base ([guid]::NewGuid().ToString('N'))
[void](New-Item -ItemType Directory -Path $work)
$zip=Join-Path $work 'source.zip'
Invoke-WebRequest -UseBasicParsing -Uri "https://github.com/$repo/archive/$Commit.zip" -OutFile $zip
Expand-Archive -LiteralPath $zip -DestinationPath $work
$root=Join-Path $work "PRISM-$Commit"
$entry=Join-Path $root 'PRISM.ps1'
if (!(Test-Path -LiteralPath $entry -PathType Leaf)) { throw 'PRISM.ps1 missing from repository archive.' }
$ps=Join-Path $env:windir 'System32\WindowsPowerShell\v1.0\powershell.exe'
$validation = & $ps -NoProfile -STA -ExecutionPolicy Bypass -File $entry -ValidateOnly 2>&1
$validationExit = $LASTEXITCODE
$validation | Out-File -LiteralPath (Join-Path $work 'validation.log') -Encoding utf8
if ($validationExit -ne 0) { $validation | Out-Host; throw 'Validation failed. PRISM was not launched.' }
if (!$Direct) { $validation | Out-Host }
$identity=[Security.Principal.WindowsIdentity]::GetCurrent()
$principal=New-Object Security.Principal.WindowsPrincipal -ArgumentList $identity
if (!$principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Start-Process -FilePath $ps -Verb RunAs -ArgumentList ('-NoProfile -STA -ExecutionPolicy Bypass -File "'+$entry+'"')
} elseif ($Direct) {
    $argsLine = '-NoProfile -STA -ExecutionPolicy Bypass -File "'+$entry+'"'
    $proc = Start-Process -FilePath $ps -ArgumentList $argsLine -WindowStyle Hidden -PassThru -RedirectStandardOutput (Join-Path $work 'startup.log') -RedirectStandardError (Join-Path $work 'startup-error.log')
    if ($proc.WaitForExit(2000) -and $proc.ExitCode -ne 0) {
        Get-Content -LiteralPath (Join-Path $work 'startup-error.log') -ErrorAction SilentlyContinue | Out-Host
        throw "PRISM failed to start. Logs: $work"
    }
} else { & $ps -NoProfile -STA -ExecutionPolicy Bypass -File $entry }
)][string]$Commit, [switch]$Direct)
$ErrorActionPreference='Stop'
$repo='omarfv/PRISM'
if (!$Commit) {
    $head=Invoke-RestMethod -Uri "https://api.github.com/repos/$repo/commits/main" -Headers @{'User-Agent'='PRISM'}
    $Commit=[string]$head.sha
}
if ($Commit -notmatch '^[0-9a-fA-F]{40}$') { throw 'Invalid commit SHA.' }
Write-Host "Source: https://github.com/$repo/tree/$Commit"
Write-Host 'Alpha software. Inspect the source before running elevated.'
if ((Read-Host 'Download and open this revision? [y/N]') -notmatch '^(y|yes)$') { return }
$base=Join-Path $env:LOCALAPPDATA 'PRISM\Source'
[void](New-Item -ItemType Directory -Path $base -Force)
$work=Join-Path $base ([guid]::NewGuid().ToString('N'))
[void](New-Item -ItemType Directory -Path $work)
$zip=Join-Path $work 'source.zip'
Invoke-WebRequest -UseBasicParsing -Uri "https://github.com/$repo/archive/$Commit.zip" -OutFile $zip
Expand-Archive -LiteralPath $zip -DestinationPath $work
$root=Join-Path $work "PRISM-$Commit"
$entry=Join-Path $root 'PRISM.ps1'
if (!(Test-Path -LiteralPath $entry -PathType Leaf)) { throw 'PRISM.ps1 missing from repository archive.' }
$ps=Join-Path $env:windir 'System32\WindowsPowerShell\v1.0\powershell.exe'
& $ps -NoProfile -STA -ExecutionPolicy Bypass -File $entry -ValidateOnly
if ($LASTEXITCODE -ne 0) { throw 'Validation failed. PRISM was not launched.' }
$identity=[Security.Principal.WindowsIdentity]::GetCurrent()
$principal=New-Object Security.Principal.WindowsPrincipal -ArgumentList $identity
if (!$principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Start-Process -FilePath $ps -Verb RunAs -ArgumentList ('-NoProfile -STA -ExecutionPolicy Bypass -File "'+$entry+'"')
} else { & $ps -NoProfile -STA -ExecutionPolicy Bypass -File $entry }
) { return }
}
$base=Join-Path $env:LOCALAPPDATA 'PRISM\Source'
[void](New-Item -ItemType Directory -Path $base -Force)
$work=Join-Path $base ([guid]::NewGuid().ToString('N'))
[void](New-Item -ItemType Directory -Path $work)
$zip=Join-Path $work 'source.zip'
Invoke-WebRequest -UseBasicParsing -Uri "https://github.com/$repo/archive/$Commit.zip" -OutFile $zip
Expand-Archive -LiteralPath $zip -DestinationPath $work
$root=Join-Path $work "PRISM-$Commit"
$entry=Join-Path $root 'PRISM.ps1'
if (!(Test-Path -LiteralPath $entry -PathType Leaf)) { throw 'PRISM.ps1 missing from repository archive.' }
$ps=Join-Path $env:windir 'System32\WindowsPowerShell\v1.0\powershell.exe'
& $ps -NoProfile -STA -ExecutionPolicy Bypass -File $entry -ValidateOnly
if ($LASTEXITCODE -ne 0) { throw 'Validation failed. PRISM was not launched.' }
$identity=[Security.Principal.WindowsIdentity]::GetCurrent()
$principal=New-Object Security.Principal.WindowsPrincipal -ArgumentList $identity
if (!$principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Start-Process -FilePath $ps -Verb RunAs -ArgumentList ('-NoProfile -STA -ExecutionPolicy Bypass -File "'+$entry+'"')
} else { & $ps -NoProfile -STA -ExecutionPolicy Bypass -File $entry }
)][string]$Commit, [switch]$Direct)
$ErrorActionPreference='Stop'
$repo='omarfv/PRISM'
if (!$Commit) {
    $head=Invoke-RestMethod -Uri "https://api.github.com/repos/$repo/commits/main" -Headers @{'User-Agent'='PRISM'}
    $Commit=[string]$head.sha
}
if ($Commit -notmatch '^[0-9a-fA-F]{40}$') { throw 'Invalid commit SHA.' }
Write-Host "Source: https://github.com/$repo/tree/$Commit"
Write-Host 'Alpha software. Inspect the source before running elevated.'
if ((Read-Host 'Download and open this revision? [y/N]') -notmatch '^(y|yes)$') { return }
$base=Join-Path $env:LOCALAPPDATA 'PRISM\Source'
[void](New-Item -ItemType Directory -Path $base -Force)
$work=Join-Path $base ([guid]::NewGuid().ToString('N'))
[void](New-Item -ItemType Directory -Path $work)
$zip=Join-Path $work 'source.zip'
Invoke-WebRequest -UseBasicParsing -Uri "https://github.com/$repo/archive/$Commit.zip" -OutFile $zip
Expand-Archive -LiteralPath $zip -DestinationPath $work
$root=Join-Path $work "PRISM-$Commit"
$entry=Join-Path $root 'PRISM.ps1'
if (!(Test-Path -LiteralPath $entry -PathType Leaf)) { throw 'PRISM.ps1 missing from repository archive.' }
$ps=Join-Path $env:windir 'System32\WindowsPowerShell\v1.0\powershell.exe'
& $ps -NoProfile -STA -ExecutionPolicy Bypass -File $entry -ValidateOnly
if ($LASTEXITCODE -ne 0) { throw 'Validation failed. PRISM was not launched.' }
$identity=[Security.Principal.WindowsIdentity]::GetCurrent()
$principal=New-Object Security.Principal.WindowsPrincipal -ArgumentList $identity
if (!$principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Start-Process -FilePath $ps -Verb RunAs -ArgumentList ('-NoProfile -STA -ExecutionPolicy Bypass -File "'+$entry+'"')
} else { & $ps -NoProfile -STA -ExecutionPolicy Bypass -File $entry }
