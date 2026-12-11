# Common helpers; loaded only inside PRISM.
$script:DataRoot = Join-Path $env:LOCALAPPDATA 'PRISM'
$script:Cache = Join-Path $script:DataRoot 'Cache'
$script:Backup = Join-Path $script:DataRoot 'Backup'
$script:Logs = Join-Path $script:DataRoot 'Logs'
foreach ($d in @($script:Cache,$script:Backup,$script:Logs)) { [void](New-Item -ItemType Directory -Path $d -Force) }
function Write-PrismLog([string]$Message) {
    $line = '{0:HH:mm:ss}  {1}' -f (Get-Date),$Message
    Write-Host $line
    if ($script:LogFile) { Add-Content -LiteralPath $script:LogFile -Value $line -Encoding UTF8 }
}
function Save-Json($Object,[string]$Path) {
    $tmp = "$Path.tmp"
    $Object | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath $tmp -Encoding UTF8
    Move-Item -LiteralPath $tmp -Destination $Path -Force
}
function Confirm-Prism([string]$Text) {
    (Read-Host "$Text [y/N]") -match '^(y|yes)$'
}
function Invoke-Native([string]$File,[string[]]$Arguments,[int[]]$Allowed=@(0)) {
    Write-PrismLog ("Running: $File " + ($Arguments -join ' '))
    & $File @Arguments | ForEach-Object { Write-PrismLog "$_" }
    $code=$LASTEXITCODE
    if ($code -notin $Allowed) { throw "Exit code $code from $File" }
    if ($code -in @(3010,1641)) { Write-PrismLog 'Restart required.'; $script:RestartNeeded=$true }
}
function Start-Installer([string]$File,[string[]]$Arguments=@(),[int[]]$Allowed=@(0,3010,1641)) {
    $p=if ($Arguments.Count) { Start-Process -FilePath $File -ArgumentList $Arguments -Wait -PassThru } else { Start-Process -FilePath $File -Wait -PassThru }
    if ($p.ExitCode -notin $Allowed) { throw "Installer exit code $($p.ExitCode): $File" }
    if ($p.ExitCode -in @(3010,1641)) { $script:RestartNeeded=$true; Write-PrismLog 'Restart required.' }
}
function Get-Download([string]$Url,[string]$Name,[switch]$Refresh,[string]$Referer='') {
    if (([uri]$Url).Scheme -ne 'https') { throw 'HTTPS required.' }
    if ($Name -ne [IO.Path]::GetFileName($Name)) { throw 'Invalid cache file name.' }
    $dest=Join-Path $script:Cache $Name
    if ((Test-Path -LiteralPath $dest) -and -not $Refresh) { Write-PrismLog "Using cached $Name"; return $dest }
    $tmp="$dest.download"
    try {
        $opts=@{Uri=$Url;OutFile=$tmp;UseBasicParsing=$true;ErrorAction='Stop';TimeoutSec=300}
        if ($Referer) { $opts.Headers=@{Referer=$Referer} }
        Invoke-WebRequest @opts
        if ((Get-Item -LiteralPath $tmp).Length -lt 1) { throw 'Empty download.' }
        Move-Item -LiteralPath $tmp -Destination $dest -Force
        Write-PrismLog "Downloaded $Name; SHA256 $((Get-FileHash -LiteralPath $dest).Hash)"
    } finally { if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force } }
    return $dest
}
function Assert-Signed([string]$File,[string]$Publisher) {
    $sig=Get-AuthenticodeSignature -LiteralPath $File
    if ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notmatch $Publisher) { throw "Signature or publisher mismatch: $File ($($sig.Status))" }
    Write-PrismLog "Signature valid: $($sig.SignerCertificate.Subject)"
}
function Expand-PrismZip([string]$Zip,[string]$Name) {
    $dir=Join-Path $script:Cache ($Name+'-'+(Get-FileHash -LiteralPath $Zip).Hash.Substring(0,12))
    if (!(Test-Path -LiteralPath (Join-Path $dir '.complete'))) {
        [void](New-Item -ItemType Directory -Path $dir -Force)
        Expand-Archive -LiteralPath $Zip -DestinationPath $dir -Force
        Set-Content -LiteralPath (Join-Path $dir '.complete') -Value 'ok'
    }
    return $dir
}
function Get-InstalledApp([string]$Pattern) {
    $paths=@('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*','HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*','HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*')
    Get-ItemProperty -Path $paths -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -match $Pattern } | Select-Object -First 1
}
function Invoke-WingetInstall([string]$Id,[switch]$UserScope) {
    $wg=(Get-Command winget.exe -ErrorAction Stop).Source
    Invoke-Native $wg @('show','--id',$Id,'--exact','--source','winget','--accept-source-agreements')
    $argsList=@('install','--id',$Id,'--exact','--source','winget','--silent','--accept-package-agreements','--accept-source-agreements','--disable-interactivity')
    if ($UserScope) { $argsList += @('--scope','user') }
    # WinGet checks existing versions and installer hashes. Never ignore security hash errors.
    Invoke-Native $wg $argsList @(0,-1978335189,3010,1641)
}
function Update-WingetSource {
    if (!$script:WingetRefreshed) { Invoke-Native (Get-Command winget.exe -ErrorAction Stop).Source @('source','update','--name','winget'); $script:WingetRefreshed=$true }
}
function Open-OfficialPage([string]$Url,[string]$Instruction) {
    Start-Process $Url
    Write-PrismLog "MANUAL: $Instruction"
    $script:ManualRequired=$true
}
